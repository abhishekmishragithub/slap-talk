import SwiftUI

// "Her"-style voice presence. Soft radial gradient that breathes when idle,
// pulses with audio when speaking, jitters when enraged, dissolves on quit.
// This is the ONLY soft visual element in an otherwise hard-edged UI.
struct VoiceOrb: View {
    let personalityID: String
    let mood: Mood
    let isSpeaking: Bool
    let isQuit: Bool
    let inputLevel: Float          // 0..1 from mic, drives subtle live response

    @State private var phase: Double = 0
    @State private var slapPulse: CGFloat = 0
    private let timer = Timer.publish(every: 1.0/30.0, on: .main, in: .common).autoconnect()

    private let baseSize: CGFloat = 170

    private var breathe: CGFloat {
        if isQuit { return 0.78 }
        if isSpeaking {
            // Active pulse — faster, larger amplitude
            return 1.0 + 0.10 * CGFloat(sin(phase * 0.45))
                       + 0.04 * CGFloat(sin(phase * 1.3))
        }
        // Idle breath — slow + organic
        return 1.0 + 0.05 * CGFloat(sin(phase * 0.10))
                   + 0.012 * CGFloat(sin(phase * 0.35))
    }

    private var jitterX: CGFloat {
        if mood == .enraged { return 4 * CGFloat(sin(phase * 1.7)) }
        if mood == .angry   { return 1.5 * CGFloat(sin(phase * 0.9)) }
        return 0
    }
    private var jitterY: CGFloat {
        if mood == .enraged { return 4 * CGFloat(cos(phase * 2.3)) }
        if mood == .angry   { return 1.5 * CGFloat(cos(phase * 1.1)) }
        return 0
    }

    private var coreColor: Color   { Theme.primary(for: personalityID) }
    private var glowColor: Color   { Theme.accent(for: personalityID) }
    private var deepColor: Color   { Theme.deep(for: personalityID) }

    var body: some View {
        ZStack {
            // Outer halo — diffuse, big
            Circle()
                .fill(RadialGradient(
                    colors: [glowColor.opacity(isQuit ? 0.10 : 0.55),
                             glowColor.opacity(0.0)],
                    center: .center,
                    startRadius: 10,
                    endRadius: baseSize))
                .frame(width: baseSize * 2.0, height: baseSize * 2.0)
                .scaleEffect(breathe * 1.05)
                .blur(radius: 22)
                .opacity(isQuit ? 0.4 : 1.0)

            // Mid soft layer
            Circle()
                .fill(RadialGradient(
                    colors: [coreColor.opacity(isQuit ? 0.25 : 0.85),
                             glowColor.opacity(0.5),
                             deepColor.opacity(0.35)],
                    center: UnitPoint(x: 0.42, y: 0.36),
                    startRadius: 6,
                    endRadius: baseSize * 0.85))
                .frame(width: baseSize * 1.2, height: baseSize * 1.2)
                .scaleEffect(breathe)
                .blur(radius: 6)
                .offset(x: jitterX * 0.6, y: jitterY * 0.6)

            // Core orb — sharper, with a highlight specular for depth
            Circle()
                .fill(RadialGradient(
                    colors: [
                        Color.white.opacity(isQuit ? 0.30 : 0.90),
                        coreColor,
                        glowColor,
                        deepColor
                    ],
                    center: UnitPoint(x: 0.36, y: 0.30),
                    startRadius: 4,
                    endRadius: baseSize * 0.55))
                .frame(width: baseSize, height: baseSize)
                .scaleEffect(breathe + slapPulse)
                .offset(x: jitterX, y: jitterY)
                .grayscale(isQuit ? 0.85 : 0)
                .saturation(isQuit ? 0.4 : 1.0)

            // Inner specular highlight — keeps it feeling like a marble
            Circle()
                .fill(LinearGradient(
                    colors: [Color.white.opacity(0.55), Color.clear],
                    startPoint: .topLeading,
                    endPoint: .center))
                .frame(width: baseSize * 0.45, height: baseSize * 0.45)
                .offset(x: -baseSize * 0.18 + jitterX,
                        y: -baseSize * 0.20 + jitterY)
                .blur(radius: 8)
                .opacity(isQuit ? 0.0 : 0.85)
                .scaleEffect(breathe)
        }
        .frame(width: baseSize * 2.0, height: baseSize * 2.0)
        .onReceive(timer) { _ in
            phase += 0.5 + 0.6 * Double(min(1.0, inputLevel * 4))
        }
        .onChange(of: isSpeaking) { _, speaking in
            // little kick when a line begins
            if speaking {
                withAnimation(.spring(response: 0.18, dampingFraction: 0.55)) {
                    slapPulse = 0.06
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.7)) {
                        slapPulse = 0
                    }
                }
            }
        }
    }

    /// Call from outside on slap to add a transient size/recoil pop.
    func triggerSlapPulse() {
        // (kept for parity — page wires up its own onChange-driven pop)
    }
}
