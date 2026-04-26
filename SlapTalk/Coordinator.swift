import Foundation
import Combine
import SwiftUI
import AppKit

// Central state + brain. Owns the detector, player, mood arc.
final class Coordinator: ObservableObject {

    // MARK: - User-facing state
    @Published var personalityID: String = "peter" {
        didSet { resetMood() }
    }
    @Published var mood: Mood = .chill
    @Published var slapCount: Int = 0
    @Published var lastLineText: String = "Slap your laptop. I dare you."
    @Published var lastTier: SlapTier? = nil
    @Published var isQuit: Bool = false
    @Published var listening: Bool = false
    @Published var inputLevel: Float = 0
    @Published var sensitivity: Double = 1.0
    @Published var isSpeaking: Bool = false
    /// Bass-vs-mid FFT discriminator — kills clap / voice false positives.
    /// Persists to UserDefaults; defaults ON.
    @Published var realTouchGateEnabled: Bool =
        (UserDefaults.standard.object(forKey: "realTouchGateEnabled") as? Bool) ?? true {
        didSet {
            UserDefaults.standard.set(realTouchGateEnabled, forKey: "realTouchGateEnabled")
            detector?.requireBassDominant = realTouchGateEnabled
        }
    }
    /// Bass/mid ratio threshold above which a transient is accepted as a real
    /// slap. User-tunable because mic responses vary — surfaced as a slider
    /// next to the live ratio so the user can find their own sweet spot.
    @Published var bassThreshold: Double =
        (UserDefaults.standard.object(forKey: "bassThreshold") as? Double) ?? 11.0 {
        didSet {
            UserDefaults.standard.set(bassThreshold, forKey: "bassThreshold")
            detector?.bassDominantThreshold = Float(bassThreshold)
        }
    }
    /// Live FFT bass/mid energy ratio — surfaced from SlapDetector for UI debug.
    @Published var lastBassMidRatio: Float = 0
    /// True if the Sudden Motion Sensor accelerometer is present + responding.
    /// Stays false on Apple Silicon and post-2016 Intel Macs.
    @Published var smsAvailable: Bool = false
    @Published var designMode: String = UserDefaults.standard.string(forKey: "designMode") ?? "brutal" {
        didSet { UserDefaults.standard.set(designMode, forKey: "designMode") }
    }
    @Published var talkbackEnabled: Bool = UserDefaults.standard.bool(forKey: "talkbackEnabled") {
        didSet { UserDefaults.standard.set(talkbackEnabled, forKey: "talkbackEnabled") }
    }
    @Published var isAwaitingResponse: Bool = false

    /// Camera-gate: when ON, character only reacts when user is in front of
    /// the screen (face visible to webcam). Default off — opt-in.
    @Published var cameraGateEnabled: Bool = UserDefaults.standard.bool(forKey: "cameraGateEnabled") {
        didSet {
            UserDefaults.standard.set(cameraGateEnabled, forKey: "cameraGateEnabled")
            if cameraGateEnabled { faceDetector.start() } else { faceDetector.stop() }
        }
    }
    let faceDetector = FaceDetector()

    let availablePersonalities = [
        "peter", "stewie", "sergeant",
        "trump", "ramsay", "freeman", "rogan", "attenborough", "walterwhite",
    ]

    /// User-pinned voices shown on the main screen (max 3). All 9 are still
    /// reachable via the Settings → Voices grid. Persists to UserDefaults.
    @Published var favoritePersonalities: [String] = {
        let saved = UserDefaults.standard.stringArray(forKey: "favoritePersonalities")
        return saved?.isEmpty == false ? saved! : ["peter", "stewie", "sergeant"]
    }() {
        didSet {
            UserDefaults.standard.set(favoritePersonalities, forKey: "favoritePersonalities")
        }
    }

    /// Pin/unpin a personality. Cap at 3 favorites — pinning a 4th drops
    /// the oldest (FIFO). Always keeps the currently-selected personality
    /// reachable on the main screen.
    func toggleFavorite(_ id: String) {
        if let idx = favoritePersonalities.firstIndex(of: id) {
            // Unpinning — but never let favorites go below 1
            if favoritePersonalities.count > 1 {
                favoritePersonalities.remove(at: idx)
            }
        } else {
            var next = favoritePersonalities
            next.append(id)
            if next.count > 3 { next.removeFirst() }
            favoritePersonalities = next
        }
    }

    // MARK: - Internals
    let stats = SlapStats()
    private var detector: SlapDetector!
    private let player = LinePlayer()
    private let clipboardWatcher = ClipboardWatcher()
    private let screenshotWatcher = ScreenshotWatcher()
    private var lastSlapAt: Date = .distantPast
    private var prevSlapAt: Date = .distantPast    // for smart talk-back trigger
    private let comboWindow: TimeInterval = 1.5
    private var recentSlapStamps: [Date] = []
    private var idleTimer: Timer?
    private var idleTauntCount: Int = 0
    private let maxIdleTaunts: Int = 2
    private var moodDecayTimer: Timer?
    private var todTimer: Timer?
    private var firedTimeBucket: String? = nil
    private var todBucketFiredAt: Date = .distantPast
    private var leftAppAt: Date? = nil
    private var hasLeftApp: Bool = false
    private var leavingTriggered: Bool = false
    private var lastWakeAt: Date = .distantPast   // dedupes didWake vs screensDidWake
    private var cancellables = Set<AnyCancellable>()

    init() {
        self.detector = SlapDetector { [weak self] tier in self?.handleSlap(tier) }
        self.detector.onBlow = { [weak self] in self?.handleBlow() }
        self.detector.whistle.onWhistle = { [weak self] in self?.handleWhistle() }
        // Mute strategy splits into two:
        //  - SLAP detection: muted only while voice is playing. During the
        //    talk-back recording window we WANT slaps to land — slapping
        //    during recording cancels the listen and fires the new slap
        //    immediately, so rapid slaps don't get stuck behind a 5s window.
        //  - BLOW + WHISTLE: muted while voice plays AND while recording,
        //    because the user's own speech would trigger sustained-amplitude
        //    blow detection and pure-tone whistle false positives.
        self.detector.shouldIgnore = { [weak self] in
            self?.player.isPlaying ?? false
        }
        self.detector.whistle.shouldIgnore = { [weak self] in
            guard let self else { return false }
            return self.player.isPlaying || self.detector.isRecording
        }

        self.clipboardWatcher.onChange = { [weak self] kind in self?.handleClipboard(kind) }
        self.screenshotWatcher.onShot = { [weak self] in self?.handleScreenshot() }
        self.clipboardWatcher.start()
        self.screenshotWatcher.start()
        // Apply persisted real-touch gate settings to the detector
        detector.requireBassDominant = realTouchGateEnabled
        detector.bassDominantThreshold = Float(bassThreshold)

        // Mirror detector state to @Published props for UI binding
        detector.$listening.assign(to: \.listening, on: self).store(in: &cancellables)
        detector.$inputLevel.assign(to: \.inputLevel, on: self).store(in: &cancellables)
        detector.$lastBassMidRatio.assign(to: \.lastBassMidRatio, on: self).store(in: &cancellables)
        $sensitivity.sink { [weak self] v in
            self?.detector.sensitivity = Float(v)
        }.store(in: &cancellables)

        // Poll SMS availability once after a short delay — the SMC probe
        // runs async on a background queue and `isAvailable` may be false at
        // construction time even on a real Intel SMS-equipped Mac.
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
            guard let self else { return }
            self.smsAvailable = self.detector.accelerometer.isAvailable
        }
        startIdleTaunts()
        startMoodDecay()
        installSystemObservers()
        startTimeOfDayWatcher()

        // Restart camera if user previously had the gate on.
        if cameraGateEnabled { faceDetector.start() }

        // Bubble FaceDetector's @Published changes up so SettingsSheet
        // re-renders the status line as the gate opens/closes.
        faceDetector.objectWillChange
            .sink { [weak self] _ in
                DispatchQueue.main.async { self?.objectWillChange.send() }
            }
            .store(in: &cancellables)
    }

    /// Returns true when the camera gate is closed (user not present) and
    /// the gate setting is enabled. Used to suppress reactions silently.
    private var cameraGateClosed: Bool {
        cameraGateEnabled && !faceDetector.hasFace
    }

    // MARK: - Blow / whistle / clipboard / screenshot handling
    //
    // These triggers are event-driven and the user expects an immediate
    // reaction. They INTERRUPT a current line rather than getting silently
    // dropped. Cooldowns inside each watcher prevent spam.

    private func handleBlow() {
        guard !isQuit, !cameraGateClosed else { return }
        resetIdleTauntCount()
        playFromTier("blow", interrupt: true)
    }

    private func handleWhistle() {
        guard !isQuit, !cameraGateClosed else { return }
        resetIdleTauntCount()
        playFromTier("whistle", interrupt: true)
    }

    private func handleClipboard(_ kind: ClipboardKind) {
        guard !isQuit, !cameraGateClosed else { return }
        resetIdleTauntCount()
        Log.app.log("[clipboard] reaction triggered")
        playFromTier("clipboard", interrupt: true)
    }

    private func handleScreenshot() {
        guard !isQuit, !cameraGateClosed else { return }
        resetIdleTauntCount()
        Log.app.log("[screenshot] reaction triggered")
        playFromTier("screenshot", interrupt: true)
    }

    // MARK: - System observers (lid, app focus)

    private func installSystemObservers() {
        let nc = NSWorkspace.shared.notificationCenter
        nc.addObserver(forName: NSWorkspace.willSleepNotification,
                       object: nil, queue: .main) { [weak self] _ in
            // Lid closing OR system putting itself to sleep
            self?.maybePlay("lid_closing")
        }
        nc.addObserver(forName: NSWorkspace.didWakeNotification,
                       object: nil, queue: .main) { [weak self] _ in
            guard let self else { return }
            self.lastWakeAt = Date()
            // Audio engine may be frozen after sleep — kick it back to life.
            self.detector.stop()
            self.detector.start()
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
                Log.app.log("[lid] wake → playing lid_opening")
                self.playFromTier("lid_opening", interrupt: true)
            }
        }

        // Display-only sleep / wake — fires when display dims but system stays
        // awake. Distinct from full system sleep above. We dedupe so we don't
        // play BOTH lid_opening and idle_wake on a real lid open.
        nc.addObserver(forName: NSWorkspace.screensDidSleepNotification,
                       object: nil, queue: .main) { [weak self] _ in
            self?.maybePlay("idle_sleep")
        }
        nc.addObserver(forName: NSWorkspace.screensDidWakeNotification,
                       object: nil, queue: .main) { [weak self] _ in
            guard let self else { return }
            // If didWake fired recently, this is the same wake — skip.
            if Date().timeIntervalSince(self.lastWakeAt) < 5 { return }
            self.maybePlay("idle_wake")
        }

        // App focus: NSApp resign/become active
        let dnc = NotificationCenter.default
        dnc.addObserver(forName: NSApplication.willResignActiveNotification,
                       object: nil, queue: .main) { [weak self] _ in
            self?.handleAppDeactivated()
        }
        dnc.addObserver(forName: NSApplication.didBecomeActiveNotification,
                       object: nil, queue: .main) { [weak self] _ in
            self?.handleAppActivated()
        }
    }

    private func handleAppDeactivated() {
        leftAppAt = Date()
        hasLeftApp = true
        leavingTriggered = false
        // 30s threshold so casual Cmd+Tab doesn't trigger it.
        // Task-based timer instead of DispatchQueue.asyncAfter — survives
        // modal sheets / runloop weirdness reliably.
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 30_000_000_000)
            guard let self else { return }
            guard self.hasLeftApp, !self.leavingTriggered else { return }
            self.leavingTriggered = true
            Log.app.log("[appswitch] 30s elapsed, firing app_leaving")
            self.maybePlay("app_leaving")
        }
    }

    private func handleAppActivated() {
        guard hasLeftApp else { return }
        let away = Date().timeIntervalSince(leftAppAt ?? Date())
        hasLeftApp = false
        // Only play "you're back" if they were genuinely away (>20s)
        if away > 20 {
            maybePlay("app_returning")
        }
    }

    // MARK: - Time of day

    private func startTimeOfDayWatcher() {
        // Fire once on launch (after a brief delay so the welcome line lands first)
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) { [weak self] in
            self?.checkTimeOfDay(initial: true)
        }
        // Then every 10 min check whether a new time-bucket should greet
        todTimer = Timer.scheduledTimer(withTimeInterval: 600, repeats: true) { [weak self] _ in
            self?.checkTimeOfDay(initial: false)
        }
    }

    private func currentTimeBucket() -> String? {
        let h = Calendar.current.component(.hour, from: Date())
        switch h {
        case 6...10:  return "time_morning"
        case 14...16: return "time_afternoon"
        case 23, 0, 1, 2, 3: return "time_lateNight"
        default: return nil
        }
    }

    private func checkTimeOfDay(initial: Bool) {
        guard let bucket = currentTimeBucket() else { return }
        // Only fire each bucket once per ~6 hours
        if firedTimeBucket == bucket &&
           Date().timeIntervalSince(todBucketFiredAt) < 6 * 3600 {
            return
        }
        firedTimeBucket = bucket
        todBucketFiredAt = Date()
        maybePlay(bucket)
    }

    // Helper that plays only if appropriate (not quit, not mid-line)
    private func maybePlay(_ tier: String) {
        guard !isQuit else { return }
        guard !player.isPlaying else { return }
        playFromTier(tier)
    }

    // MARK: - Lifecycle

    func startListening()  { detector.start() }
    func stopListening()   { detector.stop()  }

    // MARK: - Slap handling

    private func handleSlap(_ tier: SlapTier) {
        guard !isQuit else { return }
        guard !cameraGateClosed else {
            Log.app.log("[face] gate closed — slap suppressed")
            return
        }
        resetIdleTauntCount()

        // If a talk-back recording is in progress, the user clearly wants
        // to slap rather than talk. Cancel the recording, ignore the
        // captured audio, and process the slap immediately.
        if detector.isRecording {
            Log.app.log("[talkback] slap during recording — cancelling listen window")
            _ = detector.stopRecordingAndSave()   // discards audio
            isAwaitingResponse = false
        }

        // Always track stamps + counters — even while a line is playing —
        // otherwise combos can't be detected when slapping rapidly.
        slapCount += 1
        prevSlapAt = lastSlapAt    // capture previous for smart-talkback gap test
        lastSlapAt = Date()
        lastTier = tier
        stats.recordSlap(tier: tier, personality: personalityID)
        recentSlapStamps.append(Date())
        recentSlapStamps = recentSlapStamps.filter { $0.timeIntervalSinceNow > -comboWindow }

        // Mood escalation
        let bump = max(0, tier.rawValue - 1) + 1
        let newMoodIdx = min(mood.rawValue + (bump > 1 ? 1 : 0) + (slapCount % 3 == 0 ? 1 : 0),
                             Mood.enraged.rawValue)
        let next = Mood(rawValue: newMoodIdx) ?? mood
        if next != mood { withAnimation(.spring()) { mood = next } }

        // Quit
        if mood == .enraged && slapCount >= 14 {
            playFromTier("quit", interrupt: true)
            withAnimation(.spring()) { mood = .quit; isQuit = true }
            return
        }

        // Combo: 3+ slaps inside window — ALWAYS fires, interrupts mid-line.
        if recentSlapStamps.count >= 3 {
            recentSlapStamps.removeAll()
            stats.recordCombo()
            playFromTier("combo", interrupt: true)
            return
        }

        // Regular slaps don't interrupt; they're skipped if a line is mid-flight.
        if player.isPlaying { return }
        playFromTier(chooseBucket(forTier: tier))
    }

    private func chooseBucket(forTier tier: SlapTier) -> String {
        if mood.rawValue >= Mood.angry.rawValue { return "tier3" }
        if mood == .frustrated && tier == .light { return "tier2" }
        switch tier {
        case .light:  return "tier1"
        case .medium: return "tier2"
        case .hard:   return "tier3"
        }
    }

    private func playFromTier(_ tier: String, interrupt: Bool = false) {
        let lines = ManifestStore.shared.lines(personality: personalityID, tier: tier)
        guard let line = lines.randomElement() else { return }
        let url = ManifestStore.shared.url(for: line)
        DispatchQueue.main.async { self.lastLineText = line.text }

        // CRITICAL: if a talk-back recording is currently running and we're
        // about to play a new voice line, the speakers will dump that line
        // straight into the mic and STT will transcribe Peter's own words
        // as the user's reply. Kill the recording before the line starts.
        if detector.isRecording {
            Log.app.log("[talkback] new line starting — aborting in-progress recording")
            _ = detector.stopRecordingAndSave()
            isAwaitingResponse = false
        }

        // Voice only — except 3-rapid-tap combos, which earn a fart underneath.
        let comboFart: URL? = (tier == "combo") ? ManifestStore.shared.sfxURL("fart") : nil

        DispatchQueue.main.async { self.isSpeaking = true }
        player.play(sfx: comboFart, voice: url, voiceDelay: 0,
                    interruptCurrent: interrupt) { [weak self] in
            // Run *all* completion logic on the main queue so it survives
            // even when a modal sheet is open (default-mode timers stall).
            DispatchQueue.main.async {
                guard let self else { return }
                self.isSpeaking = false
                if self.shouldListenAfter(tier: tier) {
                    Log.app.log("[talkback] queued listen after tier=\(tier)")
                    let slapAtQueue = self.lastSlapAt
                    Task { @MainActor in
                        try? await Task.sleep(nanoseconds: 150_000_000)
                        // If a NEW slap landed during this 150ms wait, the user
                        // is on a slap streak — don't start a recording window.
                        if self.lastSlapAt > slapAtQueue {
                            Log.app.log("[talkback] new slap during wait, abort listen")
                            return
                        }
                        // Or if a line is now playing (some other reaction fired) — skip.
                        if self.player.isPlaying { return }
                        self.runTalkBackListenWindow()
                    }
                }
            }
        }
    }

    // MARK: - Talk-back listen window

    private func shouldListenAfter(tier: String) -> Bool {
        guard talkbackEnabled else { return false }
        if isQuit { return false }
        let skipPrefixes = ["tb_", "idle", "time_", "quit", "lid_"]
        if skipPrefixes.contains(where: { tier.hasPrefix($0) }) { return false }
        // SMART trigger: skip listening when the user is in a slap streak.
        // If the previous slap was less than 5 seconds ago, they're hitting
        // rapidly and don't want to be interrupted by a 4s recording window.
        // Listen only on a "deliberate" slap with a real pause before it.
        if tier.hasPrefix("tier") || tier == "combo" {
            let gap = lastSlapAt.timeIntervalSince(prevSlapAt)
            if gap < 5 && gap > 0 {
                Log.app.log("[talkback] rapid slap (gap=\(gap, privacy: .public)s) — skipping listen")
                return false
            }
        }
        return true
    }

    private func runTalkBackListenWindow() {
        guard !detector.isRecording else { return }
        Log.app.log("[talkback] starting 4s listen window")
        isAwaitingResponse = true
        detector.startRecording()

        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 4_000_000_000)
            guard let self else { return }
            // If a slap cancelled the recording, isAwaitingResponse will be
            // already false. Don't pull a stale recording.
            guard self.isAwaitingResponse else {
                Log.app.log("[talkback] window cancelled mid-flight, bailing")
                return
            }
            self.isAwaitingResponse = false
            guard let result = self.detector.stopRecordingAndSave() else {
                Log.app.log("[talkback] no audio captured")
                return
            }
            // Real silence threshold: under this, the user clearly didn't say
            // anything. Don't fire a reply at all — would be too chatty.
            guard result.rms > 0.005 else {
                Log.app.log("[talkback] silence (rms=\(result.rms, privacy: .public)) — skipping")
                return
            }

            let transcript = await TalkBack.transcribe(result.url)
            if let t = transcript, !t.isEmpty {
                Log.app.log("[talkback] heard: '\(t, privacy: .public)' → \(TalkBack.classify(t), privacy: .public)")
                self.playFromTier(TalkBack.classify(t), interrupt: true)
            } else {
                // User spoke (RMS above silence threshold) but STT returned
                // nothing — too quiet to recognize. Play "I didn't catch that".
                Log.app.log("[talkback] heard speech but STT empty → tb_generic")
                self.playFromTier("tb_generic", interrupt: true)
            }
        }
    }

    // MARK: - Mood reset / decay

    private func resetMood() {
        slapCount = 0
        recentSlapStamps.removeAll()
        isQuit = false
        withAnimation(.easeInOut) {
            mood = .chill
            lastLineText = "Slap your laptop. I dare you."
        }
    }

    private func startMoodDecay() {
        // every 12s of idleness, mood drops one notch
        moodDecayTimer = Timer.scheduledTimer(withTimeInterval: 12, repeats: true) { [weak self] _ in
            guard let self else { return }
            guard !self.isQuit else { return }
            if Date().timeIntervalSince(self.lastSlapAt) > 12 && self.mood.rawValue > 0 {
                let next = Mood(rawValue: self.mood.rawValue - 1) ?? self.mood
                DispatchQueue.main.async {
                    withAnimation(.easeOut) { self.mood = next }
                }
            }
        }
    }

    // MARK: - Idle taunts

    private func startIdleTaunts() {
        idleTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            guard let self else { return }
            guard !self.isQuit else { return }
            // Cap to 2 taunts per idle session — character first says
            // "still here?" then "Lois, he forgot about me" then quiets down.
            // Resets to 0 on the next slap/blow/whistle/anything.
            guard self.idleTauntCount < self.maxIdleTaunts else { return }
            if Date().timeIntervalSince(self.lastSlapAt) > 30 && !self.player.isPlaying {
                self.idleTauntCount += 1
                self.playFromTier("idle")
            }
        }
        if let t = idleTimer { RunLoop.main.add(t, forMode: .common) }
    }

    private func resetIdleTauntCount() {
        idleTauntCount = 0
    }

    func resetEverything() {
        resetMood()
    }
}
