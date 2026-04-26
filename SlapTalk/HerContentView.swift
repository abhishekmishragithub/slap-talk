import SwiftUI

// "Her"-style alternative — solid warm color background, thin-line
// waveform as the only hero element, cream-colored minimal type, no
// borders, no shadows. Calm, contemplative. The opposite of brutalism.
//
// Same Coordinator + behavior, different presentation. Toggle via Settings.
struct HerContentView: View {
    @EnvironmentObject var coord: Coordinator
    @State private var showSettings = false

    private var bg: Color {
        // Warm terracotta — Her poster red, tinted slightly per personality
        switch coord.personalityID {
        case "peter":    return Color(red: 0.78, green: 0.30, blue: 0.18)  // burnt orange
        case "stewie":   return Color(red: 0.72, green: 0.20, blue: 0.28)  // crimson
        case "sergeant": return Color(red: 0.42, green: 0.46, blue: 0.18)  // olive
        default:         return Color(red: 0.78, green: 0.30, blue: 0.18)
        }
    }

    private var ink: Color { Color(red: 0.96, green: 0.92, blue: 0.83) }

    var body: some View {
        ZStack {
            bg.ignoresSafeArea()

            VStack(spacing: 0) {
                // Title block — minimal top label
                HStack {
                    Text("slaptalk.")
                        .font(.system(size: 12, weight: .light))
                        .tracking(2)
                        .foregroundColor(ink.opacity(0.65))
                    Spacer()
                    if coord.isQuit {
                        Button(action: coord.resetEverything) {
                            Text("revive")
                                .font(.system(size: 11, weight: .light))
                                .tracking(1.5)
                                .foregroundColor(ink)
                                .padding(.horizontal, 12).padding(.vertical, 6)
                                .overlay(Capsule().stroke(ink.opacity(0.6), lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                    // Settings access — small gear so user is never trapped in Her mode
                    Button(action: { showSettings = true }) {
                        Image(systemName: "gearshape")
                            .font(.system(size: 12, weight: .light))
                            .foregroundColor(ink.opacity(0.55))
                            .frame(width: 22, height: 22)
                    }
                    .buttonStyle(.plain)
                    .keyboardShortcut(",", modifiers: .command)
                }
                .padding(.horizontal, 36)
                .padding(.top, 28)

                Spacer()

                // The hero: thin-line waveform that morphs by mood + amplitude
                HerWaveform(
                    mood: coord.mood,
                    isSpeaking: coord.isSpeaking,
                    inputLevel: coord.inputLevel,
                    isQuit: coord.isQuit,
                    color: ink
                )
                .frame(height: 100)
                .padding(.horizontal, 60)

                // Mood: tiny color stripe under the waveform
                HerMoodStripe(mood: coord.mood, ink: ink)
                    .frame(width: 200, height: 6)
                    .padding(.top, 28)

                Spacer()

                // The line — sparse italic, bottom-positioned
                Text(coord.lastLineText)
                    .font(.system(size: 14, weight: .light, design: .serif))
                    .italic()
                    .foregroundColor(ink)
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .padding(.horizontal, 36)
                    .padding(.bottom, 16)
                    .frame(maxWidth: .infinity)

                // Personality picker — minimal pill row
                HStack(spacing: 14) {
                    ForEach(coord.availablePersonalities, id: \.self) { id in
                        let p = ManifestStore.shared.manifest.personalities[id]
                        Button(action: { coord.personalityID = id }) {
                            Text(p?.label ?? id)
                                .font(.system(size: 11, weight:
                                    coord.personalityID == id ? .medium : .light))
                                .tracking(1)
                                .foregroundColor(coord.personalityID == id
                                                 ? ink : ink.opacity(0.45))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.bottom, 20)

                // Footer credit
                Text(coord.listening ? "— listening —" : "— muted —")
                    .font(.system(size: 9, weight: .light))
                    .tracking(2)
                    .foregroundColor(ink.opacity(0.5))
                    .padding(.bottom, 24)
            }
        }
        .frame(width: 480, height: 700)
        .onAppear { coord.startListening() }
        .sheet(isPresented: $showSettings) {
            SettingsSheet().environmentObject(coord)
        }
    }
}

// MARK: - Waveform line (mood + speech driven)

struct HerWaveform: View {
    let mood: Mood
    let isSpeaking: Bool
    let inputLevel: Float
    let isQuit: Bool
    let color: Color

    @State private var phase: Double = 0
    private let timer = Timer.publish(every: 1.0/30.0, on: .main, in: .common).autoconnect()

    private var amplitude: CGFloat {
        if isQuit { return 0.05 }
        let base: CGFloat
        switch mood {
        case .chill:      base = 0.28
        case .annoyed:    base = 0.42
        case .frustrated: base = 0.55
        case .angry:      base = 0.70
        case .enraged:    base = 0.85
        case .quit:       base = 0.05
        }
        let speakingBoost: CGFloat = isSpeaking ? 0.10 : 0
        let micBoost: CGFloat = CGFloat(min(1.0, inputLevel * 4)) * 0.10
        return min(0.95, base + speakingBoost + micBoost)
    }

    private var frequency: CGFloat {
        switch mood {
        case .chill: return 1.5
        case .annoyed: return 2.2
        case .frustrated: return 3.0
        case .angry: return 4.0
        case .enraged: return 5.5
        case .quit: return 0.8
        }
    }

    var body: some View {
        Canvas { context, size in
            let path = waveform(size: size,
                                amplitude: amplitude,
                                frequency: frequency,
                                phase: phase,
                                jitter: mood == .enraged ? 0.4 :
                                        mood == .angry ? 0.15 : 0)
            context.stroke(path, with: .color(color),
                           style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
        }
        .onReceive(timer) { _ in
            phase += isSpeaking ? 0.30 : 0.10
        }
    }

    private func waveform(size: CGSize, amplitude: CGFloat,
                          frequency: CGFloat, phase: Double,
                          jitter: CGFloat) -> Path {
        var p = Path()
        let mid = size.height / 2
        let amp = size.height * 0.42 * amplitude
        let steps = 120
        for i in 0...steps {
            let x = CGFloat(i) / CGFloat(steps) * size.width
            let t = Double(i) / Double(steps)
            // Multi-harmonic wave — base sine + 2nd harmonic for organic feel
            let primary = sin(t * .pi * 2 * Double(frequency) + phase) * amp
            let secondary = sin(t * .pi * 2 * Double(frequency) * 2.3 + phase * 0.7) * amp * 0.25
            let wobble = jitter > 0
                ? CGFloat.random(in: -jitter * 6...jitter * 6) : 0
            let y = mid + CGFloat(primary + secondary) + wobble
            if i == 0 { p.move(to: CGPoint(x: x, y: y)) }
            else      { p.addLine(to: CGPoint(x: x, y: y)) }
        }
        return p
    }
}

// MARK: - Two-tone mood stripe (mimics the poster's color bars)

struct HerMoodStripe: View {
    let mood: Mood
    let ink: Color

    private var fill: CGFloat {
        switch mood {
        case .chill: return 0.15
        case .annoyed: return 0.32
        case .frustrated: return 0.50
        case .angry: return 0.70
        case .enraged: return 0.90
        case .quit: return 1.0
        }
    }

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Rectangle().fill(ink.opacity(0.22))
                Rectangle()
                    .fill(ink)
                    .frame(width: geo.size.width * fill)
                    .animation(.spring(response: 0.5, dampingFraction: 0.7),
                               value: fill)
            }
        }
    }
}
