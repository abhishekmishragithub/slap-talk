import Foundation
import AppKit
import Accelerate
import AVFoundation

// MARK: - ClipboardWatcher
//
// Polls NSPasteboard.changeCount once per second. When it ticks, classifies
// the new content (text length / URL / image / code-ish) and fires onChange
// with the category. Cooldown prevents reaction spam during heavy
// copy-paste flow.

enum ClipboardKind {
    case shortText, longText, url, image, code
}

final class ClipboardWatcher {
    private var lastCount: Int = NSPasteboard.general.changeCount
    private var timer: Timer?
    private var lastFiredAt: Date = .distantPast
    private let cooldown: TimeInterval = 8

    var onChange: ((ClipboardKind) -> Void)?

    func start() {
        guard timer == nil else { return }
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.tick()
        }
    }
    func stop() { timer?.invalidate(); timer = nil }

    private func tick() {
        let pb = NSPasteboard.general
        let prev = self.lastCount
        let curr = pb.changeCount
        guard curr != prev else { return }
        Log.app.log("[clipboard] changeCount tick \(prev) -> \(curr)")
        self.lastCount = curr
        guard Date().timeIntervalSince(self.lastFiredAt) > self.cooldown else {
            Log.app.log("[clipboard] in cooldown, skipping")
            return
        }
        let kind = classify(pb)
        if kind == .image {
            Log.app.log("[clipboard] image type - letting screenshot watcher handle")
            return
        }
        self.lastFiredAt = Date()
        onChange?(kind)
    }

    private func classify(_ pb: NSPasteboard) -> ClipboardKind {
        if pb.types?.contains(.tiff) == true || pb.types?.contains(.png) == true {
            return .image
        }
        guard let str = pb.string(forType: .string) else { return .shortText }
        let trimmed = str.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.lowercased().hasPrefix("http://") || trimmed.lowercased().hasPrefix("https://") {
            return .url
        }
        // Naive code detection: heavy punctuation density
        let punct = trimmed.filter { "{}();<>=".contains($0) }
        if Double(punct.count) / max(1.0, Double(trimmed.count)) > 0.04 { return .code }
        if trimmed.count > 250 { return .longText }
        return .shortText
    }
}

// MARK: - ScreenshotWatcher
//
// Two-pronged detection:
//  1. Filesystem: watch the user's screenshot directory (com.apple.screencapture
//     `location` default, fallback ~/Desktop) for new image files matching
//     "Screenshot " or "Screen Shot " prefix.
//  2. Pasteboard: detect when an image type is added (covers Cmd+Ctrl+Shift+3/4
//     which writes to clipboard, and Cmd+Shift+5 → "Save to clipboard").

final class ScreenshotWatcher {
    private var pasteboardLastCount: Int = NSPasteboard.general.changeCount
    private var pasteboardTimer: Timer?
    private var folderTimer: Timer?
    private var lastFiredAt: Date = .distantPast
    private let cooldown: TimeInterval = 6

    /// Folders we watch for new screenshot files.
    /// macOS 26 organizes screenshots into ~/Desktop/Auto Screenshots/, while
    /// older macOS versions drop them straight in ~/Desktop. We watch both
    /// (plus anything custom from `defaults read com.apple.screencapture location`).
    private var screenshotFolders: [String] {
        var paths: [String] = []
        if let custom = UserDefaults(suiteName: "com.apple.screencapture")?
            .string(forKey: "location") {
            paths.append((custom as NSString).expandingTildeInPath)
        }
        let home = NSHomeDirectory()
        paths.append("\(home)/Desktop")
        paths.append("\(home)/Desktop/Auto Screenshots")
        paths.append("\(home)/Pictures/Screenshots")
        // Dedupe, keep only existing dirs
        var seen = Set<String>(); var out: [String] = []
        for p in paths where !seen.contains(p) {
            seen.insert(p)
            var isDir: ObjCBool = false
            if FileManager.default.fileExists(atPath: p, isDirectory: &isDir), isDir.boolValue {
                out.append(p)
            }
        }
        return out
    }

    // Per-folder seen-file set so each watched dir keeps independent state.
    private var seenFiles: [String: Set<String>] = [:]
    private var folderInitialised = false

    var onShot: (() -> Void)?

    func start() {
        // 1. Pasteboard poll for Cmd+Ctrl+Shift+3/4/5 (screenshot → clipboard)
        pasteboardTimer = Timer.scheduledTimer(withTimeInterval: 0.6, repeats: true) { [weak self] _ in
            self?.checkPasteboard()
        }
        if let t = pasteboardTimer { RunLoop.main.add(t, forMode: .common) }

        // 2. Folder polling for Cmd+Shift+3/4/5 saving to Desktop
        folderTimer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
            self?.scanFolder()
        }
        if let t = folderTimer { RunLoop.main.add(t, forMode: .common) }
    }

    func stop() {
        pasteboardTimer?.invalidate(); pasteboardTimer = nil
        folderTimer?.invalidate(); folderTimer = nil
    }

    private func checkPasteboard() {
        let pb = NSPasteboard.general
        guard pb.changeCount != pasteboardLastCount else { return }
        pasteboardLastCount = pb.changeCount
        guard Date().timeIntervalSince(lastFiredAt) > cooldown else { return }
        if pb.types?.contains(.tiff) == true || pb.types?.contains(.png) == true {
            Log.app.log("[screenshot] image type on clipboard → fire")
            lastFiredAt = Date()
            DispatchQueue.main.async { [weak self] in self?.onShot?() }
        }
    }

    private func scanFolder() {
        let folders = self.screenshotFolders
        if !self.folderInitialised {
            for path in folders {
                let items = (try? FileManager.default.contentsOfDirectory(atPath: path)) ?? []
                self.seenFiles[path] = Set(items)
                Log.app.log("[screenshot] watching '\(path, privacy: .public)' (\(items.count) files)")
            }
            self.folderInitialised = true
            return
        }
        for path in folders {
            let items = (try? FileManager.default.contentsOfDirectory(atPath: path)) ?? []
            let prev = self.seenFiles[path] ?? Set()
            let new = Set(items).subtracting(prev)
            self.seenFiles[path] = Set(items)
            for f in new {
                let lower = f.lowercased()
                let isImg = lower.hasSuffix(".png") || lower.hasSuffix(".jpg")
                          || lower.hasSuffix(".jpeg") || lower.hasSuffix(".heic")
                let looksLikeShot = lower.hasPrefix("screenshot ")
                                  || lower.hasPrefix("screen shot ")
                                  || lower.hasPrefix("scr-")     // some macOS variants
                                  || path.contains("Screenshots")  // any file in a Screenshots folder
                let isScreenshot = isImg && looksLikeShot
                Log.app.log("[screenshot] new in '\(path, privacy: .public)': '\(f, privacy: .public)' shot=\(isScreenshot)")
                if isScreenshot,
                   Date().timeIntervalSince(self.lastFiredAt) > self.cooldown {
                    self.lastFiredAt = Date()
                    DispatchQueue.main.async { [weak self] in self?.onShot?() }
                    return
                }
            }
        }
    }
}

// MARK: - WhistleDetector
//
// FFT-based whistle detection on the SAME mic buffers SlapDetector taps.
// Whistle = sustained pure-tone in 1500–3500 Hz. We compute the magnitude
// spectrum on each buffer, find the peak bin, score it as "whistle-like" if:
//   • peak frequency is in band
//   • peak magnitude dominates total energy (narrowband)
//   • condition holds for ≥ ~250 ms continuously
// Cooldown after fire so a 3-second whistle doesn't trigger repeatedly.

final class WhistleDetector {
    var onWhistle: (() -> Void)?
    /// Returns true to skip processing entirely (e.g. while voice plays).
    var shouldIgnore: () -> Bool = { false }

    private let fftSize: Int = 1024
    private var fftSetup: vDSP_DFT_Setup?
    private var window: [Float]
    private var realIn:  [Float]
    private var imagIn:  [Float]
    private var realOut: [Float]
    private var imagOut: [Float]
    private var sustainedFrames = 0
    private var lastFiredAt: Date = .distantPast
    private let cooldown: TimeInterval = 4.0

    init() {
        window  = [Float](repeating: 0, count: fftSize)
        vDSP_hann_window(&window, vDSP_Length(fftSize), Int32(vDSP_HANN_NORM))
        realIn  = [Float](repeating: 0, count: fftSize)
        imagIn  = [Float](repeating: 0, count: fftSize)
        realOut = [Float](repeating: 0, count: fftSize)
        imagOut = [Float](repeating: 0, count: fftSize)
        fftSetup = vDSP_DFT_zop_CreateSetup(nil, vDSP_Length(fftSize), .FORWARD)
    }

    deinit {
        if let s = fftSetup { vDSP_DFT_DestroySetup(s) }
    }

    /// Feed a mono float buffer plus sample rate. Call from the audio tap.
    func feed(samples: UnsafeBufferPointer<Float>, sampleRate: Double) {
        if shouldIgnore() {
            sustainedFrames = 0
            return
        }
        guard samples.count >= fftSize, let setup = fftSetup else { return }

        // Apply window
        for i in 0..<fftSize {
            realIn[i] = samples[i] * window[i]
            imagIn[i] = 0
        }
        // FFT
        vDSP_DFT_Execute(setup, realIn, imagIn, &realOut, &imagOut)
        // Magnitude
        var mags = [Float](repeating: 0, count: fftSize / 2)
        for i in 0..<(fftSize / 2) {
            mags[i] = realOut[i] * realOut[i] + imagOut[i] * imagOut[i]
        }
        // Find peak bin (skip DC)
        var peakIdx = 1
        var peakVal: Float = 0
        var totalEnergy: Float = 0
        for i in 1..<(fftSize / 2) {
            totalEnergy += mags[i]
            if mags[i] > peakVal { peakVal = mags[i]; peakIdx = i }
        }
        // Bin → frequency
        let binWidth = sampleRate / Double(fftSize)
        let peakFreq = Double(peakIdx) * binWidth
        // Whistle scoring
        let inBand = peakFreq > 1500 && peakFreq < 3800
        let dominance = totalEnergy > 0 ? peakVal / totalEnergy : 0
        let strong = peakVal > 0.04   // require some absolute energy (ignore quiet rooms)
        if inBand && strong && dominance > 0.18 {
            sustainedFrames += 1
        } else {
            sustainedFrames = max(0, sustainedFrames - 1)
        }
        // ~22ms / frame at 1024-sample buffers @ 48k → 12 frames ≈ 270ms
        if sustainedFrames > 12,
           Date().timeIntervalSince(lastFiredAt) > cooldown {
            sustainedFrames = 0
            lastFiredAt = Date()
            DispatchQueue.main.async { [weak self] in self?.onWhistle?() }
        }
    }
}
