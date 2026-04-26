import AVFoundation
import Accelerate
import Combine

// Listens to the microphone, fires when a slap-like transient is detected.
// "Slap" = sudden energy spike well above the running noise floor PLUS
// a bass-heavy spectrum (real impact on aluminum thumps in 50–300Hz).
// Claps and voice are mid-band heavy (800–2000Hz) and get rejected.
final class SlapDetector: ObservableObject {
    @Published var listening = false
    @Published var inputLevel: Float = 0   // 0..1, smoothed; for UI meter

    let onSlap: (SlapTier) -> Void
    var onBlow: (() -> Void)?
    let whistle = WhistleDetector()
    /// Returns true while a voice line is playing — mic input is then
    /// ignored so speaker feedback doesn't trigger false slaps/blows.
    var shouldIgnore: () -> Bool = { false }

    /// When true, require bass-dominant spectrum to fire a slap. Filters
    /// claps + voice. Default ON — turn off in Settings to fall back to
    /// the older amplitude-only behavior.
    var requireBassDominant: Bool = true
    /// Minimum bass/mid energy ratio to accept as a real slap. Tunable
    /// from Settings because different mics produce different ratios on
    /// the same physical impact. Empirical defaults: clap≈8, slap≈13 on
    /// a stock 14" MBP — 11 puts the threshold cleanly between them.
    var bassDominantThreshold: Float = 11.0
    /// Last computed bass/mid energy ratio (for UI debug + tuning).
    @Published var lastBassMidRatio: Float = 0

    // Recording-on-demand for talk-back STT.
    private(set) var isRecording: Bool = false
    private var recordedFrames: [Float] = []
    private var recordSampleRate: Double = 0

    private let engine = AVAudioEngine()
    private var noiseFloor: Float = 0.005
    private var lastSlapAt: Date = .distantPast
    private let cooldown: TimeInterval = 0.8

    // Sustained-energy tracking for BLOW detection.
    // A blow is a non-impulsive sustained mid-amplitude noise (like wind on a mic).
    private var sustainedFrames: Int = 0
    private var lastBlowAt: Date = .distantPast
    private let blowCooldown: TimeInterval = 2.5

    // Tier thresholds (peak amplitude). Tuned for typical built-in mic; adjust
    // via SettingsSheet sensitivity slider if needed.
    var sensitivity: Float = 1.0   // 0.5 (less sensitive) … 2.0 (more)

    // Tracks the previous buffer's peak so we can verify a slap is an
    // *impulse* (sudden spike) and not sustained voice (slower envelope).
    private var prevBufferPeak: Float = 0

    // FFT scratch for bass/mid band-energy analysis on every buffer.
    // 1024 bins @ 48kHz ≈ 47Hz/bin — fine enough to separate bass (50-300Hz)
    // from mid (800-2000Hz) clearly.
    private let fftSize: Int = 1024
    private var fftSetup: vDSP_DFT_Setup?
    private var fftWindow: [Float] = []
    private var fftReal:   [Float] = []
    private var fftImag:   [Float] = []
    private var fftRealOut:[Float] = []
    private var fftImagOut:[Float] = []

    // Optional accelerometer cross-check. On Intel Macs with the Sudden
    // Motion Sensor, a real slap spikes the accelerometer within ~50ms of
    // the mic impulse. On Apple Silicon the SMS hardware doesn't exist —
    // accelerometer.isAvailable returns false and we silently skip the gate.
    let accelerometer = SMCAccelerometer()

    init(onSlap: @escaping (SlapTier) -> Void) {
        self.onSlap = onSlap
        fftWindow = [Float](repeating: 0, count: fftSize)
        vDSP_hann_window(&fftWindow, vDSP_Length(fftSize), Int32(vDSP_HANN_NORM))
        fftReal    = [Float](repeating: 0, count: fftSize)
        fftImag    = [Float](repeating: 0, count: fftSize)
        fftRealOut = [Float](repeating: 0, count: fftSize)
        fftImagOut = [Float](repeating: 0, count: fftSize)
        fftSetup   = vDSP_DFT_zop_CreateSetup(nil, vDSP_Length(fftSize), .FORWARD)
        accelerometer.start()
    }

    deinit {
        if let s = fftSetup { vDSP_DFT_DestroySetup(s) }
    }

    func start() {
        guard !engine.isRunning else { return }
        let input = engine.inputNode

        // We previously enabled voice-processing IO for AEC. It killed slap
        // sensitivity on this machine — slaps stopped registering. Reverting:
        // raw mic stream, no AEC. Trade-off: speaker feedback during a voice
        // line, which we already mute via `shouldIgnore`. Slaps fire reliably
        // at rest and immediately after a line ends, which is what matters.

        let format = input.inputFormat(forBus: 0)
        input.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buf, _ in
            self?.process(buf)
        }
        do {
            try engine.start()
            DispatchQueue.main.async { self.listening = true }
        } catch {
            Log.app.log("Audio engine failed: \(error.localizedDescription)")
        }
    }

    func stop() {
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        DispatchQueue.main.async { self.listening = false }
    }

    private func process(_ buf: AVAudioPCMBuffer) {
        guard let chs = buf.floatChannelData else { return }
        let frameLen = Int(buf.frameLength)
        let ch0 = chs[0]

        // Recording mode (talk-back STT) — capture mono frames at native rate.
        if isRecording {
            recordSampleRate = buf.format.sampleRate
            recordedFrames.append(contentsOf:
                UnsafeBufferPointer(start: ch0, count: frameLen))
        }

        // Speaker feedback gate — while a voice line is playing, mic input
        // is dominated by our own output. Skip detection AND reset internal
        // state so the noise floor / sustained counters don't carry poisoned
        // values into the next quiet window.
        if shouldIgnore() {
            sustainedFrames = 0
            noiseFloor = max(0.005, noiseFloor * 0.95)
            return
        }

        // Feed the whistle detector with the same buffer
        let bp = UnsafeBufferPointer(start: ch0, count: frameLen)
        whistle.feed(samples: bp, sampleRate: buf.format.sampleRate)

        // peak amplitude in this buffer
        var peak: Float = 0
        for i in 0..<frameLen {
            let v = abs(ch0[i])
            if v > peak { peak = v }
        }

        // smooth UI level (separate from detection)
        let smoothed = (inputLevel * 0.7) + (min(peak, 1.0) * 0.3)
        DispatchQueue.main.async { self.inputLevel = smoothed }

        // update running noise floor (slow EMA, only when not slapping)
        if peak < 0.15 {
            noiseFloor = (noiseFloor * 0.98) + (peak * 0.02)
        }

        let now = Date()

        // ===== Slap (transient) =====
        // Three gates so voice / typing / coughing doesn't trigger:
        //   1. absolute amplitude > 0.30 (voice peaks ~0.10–0.20, slap is 0.4+)
        //   2. peak > 4× running noise-floor (rules out steady high background)
        //   3. impulse test: peak is at least 3× the previous buffer's peak
        //      (real slap = sudden spike; voice = sustained, peaks similar
        //       across consecutive 22ms buffers)
        if now.timeIntervalSince(lastSlapAt) > cooldown {
            let absoluteFloor: Float = 0.30 / sensitivity
            let ratioFloor:    Float = 4.0  / sensitivity
            let isImpulse = peak > prevBufferPeak * 3 || prevBufferPeak < 0.05
            if peak > absoluteFloor && peak > noiseFloor * ratioFloor && isImpulse {

                // Spectral check — real slaps thump in 50-300Hz; claps/voice
                // peak in 800-2000Hz. Only run the FFT on the rare candidate
                // buffer that already passed the cheap amplitude tests.
                let ratio = bassMidRatio(buffer: ch0, count: frameLen,
                                         sampleRate: buf.format.sampleRate)
                let captured = ratio
                DispatchQueue.main.async { self.lastBassMidRatio = captured }

                // Bass-dominant gate. Threshold is user-tunable — different
                // mics give different absolute ratios for the same physical
                // event. Live readout in Settings lets the user dial it in.
                if requireBassDominant && ratio < bassDominantThreshold {
                    Log.app.log("[slap] REJECTED non-bass impulse peak=\(peak, privacy: .public) bass/mid=\(ratio, privacy: .public) thresh=\(self.bassDominantThreshold, privacy: .public)  (probably clap/voice)")
                    prevBufferPeak = peak
                    return
                }

                // Optional accelerometer cross-check — if SMS hardware exists
                // and DIDN'T move, this was sound only (clap, voice, table thump
                // far from the laptop). On Apple Silicon, isAvailable is false
                // and we skip the gate.
                if accelerometer.isAvailable && !accelerometer.recentSpike(within: 0.15) {
                    Log.app.log("[slap] REJECTED no-accel-spike peak=\(peak, privacy: .public) bass/mid=\(ratio, privacy: .public)  (sound-only, no physical impact)")
                    prevBufferPeak = peak
                    return
                }

                lastSlapAt = now
                sustainedFrames = 0
                let tier = classify(peak: peak)
                let accelNote = self.accelerometer.isAvailable ? " accel=YES" : " accel=N/A"
                Log.app.log("[slap] FIRED tier=\(tier.rawValue, privacy: .public) peak=\(peak, privacy: .public) bass/mid=\(captured, privacy: .public)\(accelNote, privacy: .public)")
                prevBufferPeak = peak
                DispatchQueue.main.async { self.onSlap(tier) }
                return
            }
        }
        prevBufferPeak = peak

        // ===== Blow (sustained, non-impulsive) =====
        // Blowing on the mic puts a sustained gust of air on it — high RMS
        // but no sharp transient. We accept a much wider amplitude band and
        // a shorter sustain window so this triggers reliably on real blows.
        let blowLow:  Float = 0.025 / sensitivity   // above quiet ambient
        let blowHigh: Float = 0.55  / sensitivity   // generous: real blows can be loud
        let inBlowBand = peak > blowLow && peak < blowHigh && peak > noiseFloor * 2
        if inBlowBand {
            sustainedFrames += 1
        } else {
            sustainedFrames = max(0, sustainedFrames - 1)
        }
        // ~22ms per frame; 12 frames ≈ 270ms of sustained mid-band noise.
        if sustainedFrames > 12,
           now.timeIntervalSince(lastBlowAt) > blowCooldown {
            sustainedFrames = 0
            lastBlowAt = now
            DispatchQueue.main.async { self.onBlow?() }
        }
    }

    /// Returns ratio of bass-band energy (50–300 Hz) to mid-band energy
    /// (800–2000 Hz) in the given buffer. Slaps on aluminum thud → ratio
    /// well above 1.0. Claps + voice spike mid-band → ratio well below 1.0.
    private func bassMidRatio(buffer: UnsafePointer<Float>, count: Int,
                              sampleRate: Double) -> Float {
        guard let setup = fftSetup, count >= fftSize else { return 0 }

        // Window + copy into FFT buffer
        for i in 0..<fftSize {
            fftReal[i] = buffer[i] * fftWindow[i]
            fftImag[i] = 0
        }
        vDSP_DFT_Execute(setup, fftReal, fftImag, &fftRealOut, &fftImagOut)

        let binWidth = Float(sampleRate) / Float(fftSize)
        let bassLowBin  = max(1, Int(50.0   / binWidth))
        let bassHighBin = min(fftSize / 2, Int(300.0  / binWidth))
        let midLowBin   = max(1, Int(800.0  / binWidth))
        let midHighBin  = min(fftSize / 2, Int(2000.0 / binWidth))

        var bass: Float = 0
        for i in bassLowBin...bassHighBin {
            bass += fftRealOut[i] * fftRealOut[i] + fftImagOut[i] * fftImagOut[i]
        }
        var mid: Float = 0
        for i in midLowBin...midHighBin {
            mid += fftRealOut[i] * fftRealOut[i] + fftImagOut[i] * fftImagOut[i]
        }
        // Normalize per-bin so band widths don't bias the ratio.
        let bassBins = Float(bassHighBin - bassLowBin + 1)
        let midBins  = Float(midHighBin  - midLowBin  + 1)
        let bassPerBin = bass / bassBins
        let midPerBin  = max(1e-9, mid / midBins)
        return bassPerBin / midPerBin
    }

    private func classify(peak: Float) -> SlapTier {
        let s = sensitivity
        if peak > 0.60 / s { return .hard }
        if peak > 0.42 / s { return .medium }
        return .light
    }

    // MARK: - Recording (for talk-back STT)

    func startRecording() {
        recordedFrames.removeAll(keepingCapacity: true)
        isRecording = true
    }

    struct RecordingResult {
        let url: URL
        let peak: Float
        let rms: Float
    }

    /// Stop recording, normalize gain (boost quiet speech up to ~0.7 peak so
    /// Pulse STT can recognize it), write a 16-bit PCM mono WAV, return it.
    func stopRecordingAndSave() -> RecordingResult? {
        isRecording = false
        var frames = recordedFrames
        recordedFrames.removeAll(keepingCapacity: true)
        guard !frames.isEmpty, recordSampleRate > 0 else { return nil }

        // Measure first
        var peak: Float = 0
        for s in frames where abs(s) > peak { peak = abs(s) }
        let rms = sqrt(frames.reduce(Float(0)) { $0 + $1 * $1 } / Float(frames.count))

        // Auto-gain — STT typically wants peak > 0.4. Quiet recordings get
        // scaled up so STT recognizes the speech instead of silently rejecting.
        if peak > 0.005 && peak < 0.55 {
            let gain = min(8.0, 0.65 / peak)
            for i in 0..<frames.count { frames[i] *= gain }
            Log.app.log("[recording] normalized gain=\(gain, privacy: .public)x (was peak=\(peak, privacy: .public))")
        }

        Log.app.log("[recording] frames=\(frames.count) rate=\(Int(self.recordSampleRate))Hz peak=\(peak, privacy: .public) rms=\(rms, privacy: .public)")

        let cacheDir = (FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory)
            .appendingPathComponent("SlapTalk", isDirectory: true)
        try? FileManager.default.createDirectory(at: cacheDir, withIntermediateDirectories: true)
        let url = cacheDir.appendingPathComponent("rec_\(Int(Date().timeIntervalSince1970)).wav")
        writeWAV(samples: frames, sampleRate: Int(recordSampleRate), to: url)
        return RecordingResult(url: url, peak: peak, rms: rms)
    }

    private func writeWAV(samples: [Float], sampleRate: Int, to url: URL) {
        let dataBytes = samples.count * 2
        let blockAlign: UInt16 = 2
        let bitsPerSample: UInt16 = 16
        let byteRate = UInt32(sampleRate) * UInt32(blockAlign)

        var d = Data()
        d.append(contentsOf: Array("RIFF".utf8))
        d.append(contentsOf: toBytes(UInt32(36 + dataBytes)))
        d.append(contentsOf: Array("WAVE".utf8))
        d.append(contentsOf: Array("fmt ".utf8))
        d.append(contentsOf: toBytes(UInt32(16)))
        d.append(contentsOf: toBytes(UInt16(1)))                 // PCM
        d.append(contentsOf: toBytes(UInt16(1)))                 // mono
        d.append(contentsOf: toBytes(UInt32(sampleRate)))
        d.append(contentsOf: toBytes(byteRate))
        d.append(contentsOf: toBytes(blockAlign))
        d.append(contentsOf: toBytes(bitsPerSample))
        d.append(contentsOf: Array("data".utf8))
        d.append(contentsOf: toBytes(UInt32(dataBytes)))
        // PCM samples
        d.reserveCapacity(d.count + dataBytes)
        for s in samples {
            let clamped = max(-1.0, min(1.0, s))
            let i16 = Int16(clamped * 32767)
            d.append(UInt8(truncatingIfNeeded: Int(i16) & 0xff))
            d.append(UInt8(truncatingIfNeeded: (Int(i16) >> 8) & 0xff))
        }
        try? d.write(to: url)
    }

    private func toBytes<T: FixedWidthInteger>(_ value: T) -> [UInt8] {
        withUnsafeBytes(of: value.littleEndian) { Array($0) }
    }
}
