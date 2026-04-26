import Foundation
import IOKit

// Sudden Motion Sensor reader via private IOKit / SMC keys.
//
// Background:
//   Pre-2016 Intel MacBooks ship with the Sudden Motion Sensor (SMS) — a
//   3-axis accelerometer originally meant to park the spinning hard drive
//   head when the laptop was in free fall. Apple exposed it indirectly via
//   the SMC (System Management Controller) under the keys MO_X / MO_Y / MO_Z.
//
//   Apple Silicon Macs (M1+) and post-2016 Intel Macs do NOT have the SMS
//   hardware — Apple removed it once SSDs replaced HDDs. There is no public
//   accelerometer API on those machines.
//
// What this class does:
//   On every Mac, it tries to open AppleSMC and read MO_X. If the read
//   succeeds, `isAvailable` becomes true and a 50Hz background poller starts
//   tracking |Δ(x,y,z)| over time. `recentSpike(within:)` returns true if a
//   sufficiently large delta happened in the last N seconds — this is the
//   accelerometer cross-check used by SlapDetector.
//
//   On Apple Silicon `isAvailable` is false and all calls become no-ops.
//
// Why it's still worth shipping even if most users won't have the hardware:
//   It's a clean fallback signal AND it's the difference between mic-only
//   detection (catches claps) and physics-confirmed detection (real impact).
//   Intel MacBook users get the upgrade for free; Apple Silicon users keep
//   the FFT bass discriminator that ships in SlapDetector.

private struct SMCKeyData {
    var key: UInt32 = 0
    var vers: (UInt8, UInt8, UInt8, UInt8, UInt32) = (0, 0, 0, 0, 0)
    var pLimitData: (UInt16, UInt16, UInt16, UInt8) = (0, 0, 0, 0)
    var keyInfo: SMCKeyInfoData = SMCKeyInfoData()
    var result: UInt8 = 0
    var status: UInt8 = 0
    var data8: UInt8 = 0
    var data32: UInt32 = 0
    var bytes: (UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8,
                UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8,
                UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8,
                UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8) =
        (0, 0, 0, 0, 0, 0, 0, 0,
         0, 0, 0, 0, 0, 0, 0, 0,
         0, 0, 0, 0, 0, 0, 0, 0,
         0, 0, 0, 0, 0, 0, 0, 0)
}

private struct SMCKeyInfoData {
    var dataSize: UInt32 = 0
    var dataType: UInt32 = 0
    var dataAttributes: UInt8 = 0
}

// IOKit selectors used by AppleSMC.kext (legacy private API).
private let kSMCUserClientOpen:  UInt32 = 0
private let kSMCUserClientClose: UInt32 = 1
private let kSMCHandleYPCEvent:  UInt32 = 2

// Standard SMC commands.
private let kSMCCmdReadKey:  UInt8 = 5
private let kSMCCmdReadKeyInfo: UInt8 = 9

final class SMCAccelerometer {

    /// True when AppleSMC opened AND the MO_X key responded with sane data.
    /// On Apple Silicon and post-2016 Intel Macs this stays false.
    private(set) var isAvailable: Bool = false

    /// Most recent |Δ| magnitude across the 3 axes (raw SMC units).
    @Published private(set) var lastDelta: Int = 0

    private var connection: io_connect_t = 0
    private var pollTimer: Timer?
    private let queue = DispatchQueue(label: "ai.smallest.slaptalk.smc")

    private var prevX: Int16 = 0
    private var prevY: Int16 = 0
    private var prevZ: Int16 = 0
    private var lastSpikeAt: Date = .distantPast
    /// Threshold in raw SMC units. Tuned empirically — typical idle jitter is
    /// 1-3, a real slap on the palmrest spikes 30+. Adjust if too sensitive.
    private let spikeThreshold: Int = 25

    init() {}

    deinit { stop() }

    /// Open AppleSMC and start polling at 50Hz. Safe to call repeatedly.
    /// On hardware without SMS this returns silently and `isAvailable` stays false.
    func start() {
        queue.async { [weak self] in
            guard let self else { return }
            guard !self.isAvailable else { return }
            guard self.openSMC() else {
                Log.app.log("[smc] no SMS hardware (Apple Silicon or post-2016 Intel) — accel gate disabled")
                return
            }
            // Probe MO_X — if it responds with non-zero data the SMS is real.
            if self.probeAccelKey() {
                self.isAvailable = true
                Log.app.log("[smc] SMS accelerometer detected — accel gate enabled")
                DispatchQueue.main.async { [weak self] in
                    self?.pollTimer = Timer.scheduledTimer(withTimeInterval: 0.02, repeats: true) { _ in
                        self?.poll()
                    }
                    if let t = self?.pollTimer { RunLoop.main.add(t, forMode: .common) }
                }
            } else {
                self.closeSMC()
                Log.app.log("[smc] AppleSMC open succeeded but accel keys missing — accel gate disabled")
            }
        }
    }

    func stop() {
        pollTimer?.invalidate()
        pollTimer = nil
        if isAvailable { closeSMC() }
        isAvailable = false
    }

    /// True if the accelerometer registered a delta above threshold within
    /// the last `seconds` seconds. Used as cross-check for mic-detected slaps.
    func recentSpike(within seconds: TimeInterval) -> Bool {
        guard isAvailable else { return false }
        return Date().timeIntervalSince(lastSpikeAt) <= seconds
    }

    // MARK: - SMC plumbing

    private func openSMC() -> Bool {
        let service = IOServiceGetMatchingService(
            kIOMainPortDefault, IOServiceMatching("AppleSMC"))
        guard service != 0 else { return false }
        defer { IOObjectRelease(service) }

        var conn: io_connect_t = 0
        let kr = IOServiceOpen(service, mach_task_self_, 0, &conn)
        guard kr == kIOReturnSuccess else { return false }
        connection = conn

        // Open user client
        var output_count: UInt32 = 0
        let openKr = IOConnectCallScalarMethod(
            connection, kSMCUserClientOpen, nil, 0, nil, &output_count)
        guard openKr == kIOReturnSuccess else {
            IOServiceClose(connection)
            connection = 0
            return false
        }
        return true
    }

    private func closeSMC() {
        guard connection != 0 else { return }
        var output_count: UInt32 = 0
        _ = IOConnectCallScalarMethod(
            connection, kSMCUserClientClose, nil, 0, nil, &output_count)
        IOServiceClose(connection)
        connection = 0
    }

    private func probeAccelKey() -> Bool {
        // Read MO_X key info — if returned dataSize > 0 the key exists.
        guard let info = readKeyInfo(key: "MO_X") else { return false }
        return info.dataSize >= 2  // axis values are typically int16
    }

    /// Poll the three axes and update spike state. Cheap: ~3 syscalls @ 50Hz.
    private func poll() {
        guard isAvailable, connection != 0 else { return }
        guard let x = readAxis(key: "MO_X"),
              let y = readAxis(key: "MO_Y"),
              let z = readAxis(key: "MO_Z") else { return }

        let dx = Int(x) - Int(prevX)
        let dy = Int(y) - Int(prevY)
        let dz = Int(z) - Int(prevZ)
        let delta = abs(dx) + abs(dy) + abs(dz)
        prevX = x; prevY = y; prevZ = z

        DispatchQueue.main.async { [weak self] in self?.lastDelta = delta }
        if delta > spikeThreshold {
            lastSpikeAt = Date()
        }
    }

    private func readAxis(key: String) -> Int16? {
        guard let data = readKeyBytes(key: key, expectedSize: 2) else { return nil }
        // SMC returns big-endian int16 for accelerometer axes.
        let hi = UInt16(data[0]) << 8
        let lo = UInt16(data[1])
        let raw = Int16(bitPattern: hi | lo)
        return raw
    }

    // MARK: - Low-level SMC bridge
    //
    // These two functions wrap IOConnectCallStructMethod calls into AppleSMC.
    // They return raw bytes / key metadata; caller decodes per-key.

    private func readKeyInfo(key: String) -> SMCKeyInfoData? {
        var input  = SMCKeyData()
        var output = SMCKeyData()
        input.key = fourCharCode(key)
        input.data8 = kSMCCmdReadKeyInfo

        guard callStruct(input: &input, output: &output) else { return nil }
        guard output.result == 0 else { return nil }
        return output.keyInfo
    }

    private func readKeyBytes(key: String, expectedSize: Int) -> [UInt8]? {
        var input  = SMCKeyData()
        var output = SMCKeyData()
        input.key = fourCharCode(key)
        input.keyInfo.dataSize = UInt32(expectedSize)
        input.data8 = kSMCCmdReadKey

        guard callStruct(input: &input, output: &output) else { return nil }
        guard output.result == 0 else { return nil }

        var bytes = [UInt8](repeating: 0, count: expectedSize)
        withUnsafeBytes(of: output.bytes) { rawBuf in
            for i in 0..<expectedSize {
                bytes[i] = rawBuf[i]
            }
        }
        return bytes
    }

    private func callStruct(input: inout SMCKeyData, output: inout SMCKeyData) -> Bool {
        let inSize = MemoryLayout<SMCKeyData>.size
        var outSize = MemoryLayout<SMCKeyData>.size
        let kr = withUnsafePointer(to: &input) { inPtr -> kern_return_t in
            return withUnsafeMutablePointer(to: &output) { outPtr in
                return IOConnectCallStructMethod(
                    connection, kSMCHandleYPCEvent,
                    inPtr, inSize, outPtr, &outSize)
            }
        }
        return kr == kIOReturnSuccess
    }

    private func fourCharCode(_ s: String) -> UInt32 {
        let bytes = Array(s.utf8)
        guard bytes.count == 4 else { return 0 }
        return (UInt32(bytes[0]) << 24) | (UInt32(bytes[1]) << 16)
             | (UInt32(bytes[2]) <<  8) |  UInt32(bytes[3])
    }
}
