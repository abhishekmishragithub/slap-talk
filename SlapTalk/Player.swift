import AVFoundation

// Plays one voice line at a time + optional SFX layered on top.
// SFX uses its own AVAudioPlayer instance so it can overlap with the voice
// (e.g. slap THWACK plays while Peter Griffin starts ranting).
final class LinePlayer: NSObject, AVAudioPlayerDelegate {
    private var voicePlayer: AVAudioPlayer?
    private var sfxPlayers: [AVAudioPlayer] = []   // keep refs alive while playing
    private(set) var isPlaying = false
    var onFinish: (() -> Void)?

    /// Play `sfx` immediately, then `voice` after `voiceDelay` seconds.
    /// SFX always plays — even if voice is already speaking — because it
    /// uses its own player. Voice is exclusive unless `interruptCurrent`
    /// is set (combos use it).
    func play(sfx: URL?, voice: URL, voiceDelay: TimeInterval = 0.0,
              interruptCurrent: Bool = false,
              completion: @escaping () -> Void) {

        // SFX always fires — its own AVAudioPlayer, no exclusivity needed.
        if let sfx { playSFX(sfx, gain: 0.85) }

        // Voice — interrupt if requested, else skip when already speaking
        if interruptCurrent {
            voicePlayer?.stop()
            voicePlayer = nil
            isPlaying = false
        } else if isPlaying {
            completion(); return
        }

        let go: () -> Void = { [weak self] in
            guard let self else { return }
            do {
                let p = try AVAudioPlayer(contentsOf: voice)
                p.delegate = self
                p.prepareToPlay()
                self.voicePlayer = p
                self.onFinish = completion
                self.isPlaying = true
                p.play()
            } catch {
                print("voice play error: \(error)")
                completion()
            }
        }
        if voiceDelay > 0 {
            DispatchQueue.main.asyncAfter(deadline: .now() + voiceDelay, execute: go)
        } else {
            go()
        }
    }

    /// Play a one-shot SFX immediately, no voice.
    func playSFX(_ url: URL, gain: Float = 0.85) {
        do {
            let p = try AVAudioPlayer(contentsOf: url)
            p.volume = gain
            p.prepareToPlay()
            sfxPlayers.append(p)
            p.play()
            // GC after expected duration
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { [weak self, weak p] in
                self?.sfxPlayers.removeAll { $0 === p }
            }
        } catch {
            print("sfx error: \(error)")
        }
    }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully _: Bool) {
        isPlaying = false
        onFinish?()
        onFinish = nil
    }
}
