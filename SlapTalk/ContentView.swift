import SwiftUI

struct ContentView: View {
    @EnvironmentObject var coord: Coordinator
    @State private var showSettings = false
    @State private var shake: CGFloat = 0
    @State private var orbBump: CGFloat = 1.0   // brief scale on slap

    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()

            // Faint repeating dot grid for that brutalist paper feel
            DotGridBackground()
                .opacity(0.08)
                .ignoresSafeArea()

            VStack(spacing: 16) {
                header

                personalityRow

                ZStack {
                    VoiceOrb(personalityID: coord.personalityID,
                             mood: coord.mood,
                             isSpeaking: coord.isSpeaking,
                             isQuit: coord.isQuit,
                             inputLevel: coord.inputLevel)
                        .scaleEffect(orbBump)
                }
                .frame(height: 200)

                MoodMeter(mood: coord.mood, slapCount: coord.slapCount)

                Caption(text: coord.lastLineText,
                        personalityID: coord.personalityID,
                        mood: coord.mood,
                        isAwaitingResponse: coord.isAwaitingResponse)

                Spacer(minLength: 0)

                MicIndicator(listening: coord.listening,
                             level: coord.inputLevel)
            }
            .padding(.horizontal, 22)
            .padding(.top, 30)
            .padding(.bottom, 22)
        }
        .frame(width: 480, height: 700)
        .offset(x: shake)
        .onChange(of: coord.lastTier) { _, tier in
            guard let tier else { return }
            shakeAnimation(intensity: CGFloat(tier.rawValue))
            orbKick(intensity: CGFloat(tier.rawValue))
        }
        .sheet(isPresented: $showSettings) {
            SettingsSheet().environmentObject(coord)
        }
        .onAppear { coord.startListening() }
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 10) {
            ZStack {
                Rectangle()
                    .fill(Theme.primary(for: coord.personalityID))
                    .frame(width: 30, height: 30)
                    .overlay(Rectangle().stroke(.black, lineWidth: 2.5))
                    .brutalShadow(offset: 3)
                Image(systemName: "hand.raised.slash.fill")
                    .font(.system(size: 14, weight: .heavy))
                    .foregroundColor(.black)
            }

            VStack(alignment: .leading, spacing: -1) {
                Text("SLAPTALK")
                    .font(.system(size: 16, weight: .black, design: .rounded))
                    .tracking(1.5)
                    .foregroundColor(.black)
                Text("react. talk. quit.")
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundColor(Theme.textSec)
            }
            Spacer()
            if coord.isQuit {
                Button(action: coord.resetEverything) {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 10, weight: .heavy))
                        Text("REVIVE")
                            .font(.system(size: 11, weight: .heavy, design: .rounded))
                    }
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(Theme.primary(for: coord.personalityID))
                    .overlay(Rectangle().stroke(.black, lineWidth: 2))
                    .foregroundColor(.black)
                    .brutalShadow(offset: 3)
                }
                .buttonStyle(.plain)
            }
            Button(action: { showSettings = true }) {
                ZStack {
                    Rectangle()
                        .fill(Theme.panel)
                        .frame(width: 30, height: 30)
                        .overlay(Rectangle().stroke(.black, lineWidth: 2))
                        .brutalShadow(offset: 3)
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.black)
                }
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Personality picker

    private var personalityRow: some View {
        // Show only the user's pinned favorites (max 3). Full 9-voice
        // grid is reachable via Settings → Voices. Keeps main screen
        // uncluttered with full borders + proper spacing.
        HStack(spacing: 10) {
            ForEach(coord.favoritePersonalities, id: \.self) { id in
                let p = ManifestStore.shared.manifest.personalities[id]
                PersonalityCard(
                    id: id,
                    label: p?.label ?? id,
                    subtitle: p?.subtitle ?? "",
                    isSelected: coord.personalityID == id,
                    action: { coord.personalityID = id }
                )
            }
        }
    }

    // MARK: - Animations

    private func shakeAnimation(intensity: CGFloat) {
        let amount: CGFloat = 3 + intensity * 2.5
        let cycles = 3
        for i in 0..<cycles {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05 * Double(i)) {
                withAnimation(.spring(response: 0.08, dampingFraction: 0.5)) {
                    shake = (i % 2 == 0 ? -amount : amount)
                }
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05 * Double(cycles)) {
            withAnimation(.spring(response: 0.2, dampingFraction: 0.6)) {
                shake = 0
            }
        }
    }

    private func orbKick(intensity: CGFloat) {
        // Snappy scale pop on the orb on every slap
        let bump = 1.0 + 0.06 * intensity
        withAnimation(.spring(response: 0.12, dampingFraction: 0.45)) {
            orbBump = bump
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
            withAnimation(.spring(response: 0.32, dampingFraction: 0.65)) {
                orbBump = 1.0
            }
        }
    }
}

// MARK: - Background dot grid

struct DotGridBackground: View {
    var spacing: CGFloat = 22
    var dotSize: CGFloat = 1.5

    var body: some View {
        Canvas { context, size in
            let cols = Int(size.width / spacing) + 2
            let rows = Int(size.height / spacing) + 2
            for r in 0..<rows {
                for c in 0..<cols {
                    let x = CGFloat(c) * spacing
                    let y = CGFloat(r) * spacing
                    let rect = CGRect(x: x, y: y, width: dotSize, height: dotSize)
                    context.fill(Path(ellipseIn: rect), with: .color(.black))
                }
            }
        }
    }
}

// MARK: - Settings sheet

struct SettingsSheet: View {
    @EnvironmentObject var coord: Coordinator
    @Environment(\.dismiss) var dismiss
    @State private var showStats = false

    @ViewBuilder
    private func designButton(_ label: String, id: String) -> some View {
        Button(action: { coord.designMode = id }) {
            Text(label)
                .font(.system(size: 10, weight: .heavy, design: .rounded))
                .tracking(1)
                .padding(.horizontal, 10).padding(.vertical, 6)
                .background(coord.designMode == id ? Theme.primary(for: coord.personalityID)
                                                    : Theme.panel)
                .foregroundColor(.black)
        }
        .buttonStyle(.plain)
    }

    var body: some View {
        ScrollView(.vertical, showsIndicators: true) {
            VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text("SETTINGS")
                    .font(.system(size: 15, weight: .black, design: .rounded))
                    .tracking(1.5)
                    .foregroundColor(.black)
                Spacer()
                Button(action: { dismiss() }) {
                    Text("DONE")
                        .font(.system(size: 11, weight: .heavy, design: .rounded))
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .background(Theme.primary(for: coord.personalityID))
                        .overlay(Rectangle().stroke(.black, lineWidth: 2))
                        .foregroundColor(.black)
                        .brutalShadow(offset: 3)
                }
                .buttonStyle(.plain)
            }

            // Voices panel — full grid of all 9 cloned personalities.
            // Tap a card to switch active voice. Tap the star to pin/unpin
            // a voice from the main-screen favorites row (max 3 pinned).
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("VOICES")
                        .foregroundColor(.black)
                        .font(.system(size: 11, weight: .heavy, design: .rounded))
                        .tracking(1.2)
                    Spacer()
                    Text("⭐ pin · tap = use")
                        .foregroundColor(Theme.textSec)
                        .font(.system(size: 9, weight: .medium))
                }
                let cols = [GridItem(.flexible(), spacing: 8),
                            GridItem(.flexible(), spacing: 8),
                            GridItem(.flexible(), spacing: 8)]
                LazyVGrid(columns: cols, spacing: 8) {
                    ForEach(coord.availablePersonalities, id: \.self) { id in
                        let p = ManifestStore.shared.manifest.personalities[id]
                        VoicePickerCell(
                            id: id,
                            label: p?.label ?? id,
                            isSelected: coord.personalityID == id,
                            isPinned: coord.favoritePersonalities.contains(id),
                            onSelect: { coord.personalityID = id },
                            onPin:    { coord.toggleFavorite(id) }
                        )
                    }
                }
            }
            .padding(12)
            .background(Theme.panel)
            .overlay(Rectangle().stroke(.black, lineWidth: 2.5))
            .brutalShadow(offset: 3)

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: "mic.fill")
                        .font(.system(size: 11))
                        .foregroundColor(.black)
                    Text("SENSITIVITY")
                        .foregroundColor(.black)
                        .font(.system(size: 11, weight: .heavy, design: .rounded))
                        .tracking(1.2)
                    Spacer()
                    Text(String(format: "%.1f", coord.sensitivity))
                        .font(.system(.caption, design: .monospaced).bold())
                        .foregroundColor(.black)
                }
                Slider(value: $coord.sensitivity, in: 0.4...2.0)
                    .accentColor(.black)
                Text("less ←  →  more sensitive")
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundColor(Theme.textSec)
            }
            .padding(12)
            .background(Theme.panel)
            .overlay(Rectangle().stroke(.black, lineWidth: 2.5))
            .brutalShadow(offset: 3)

            // Real-touch detection panel — bass-vs-mid FFT discriminator
            // (kills clap/voice false positives) plus optional accelerometer
            // confirmation on Intel Macs that have the Sudden Motion Sensor.
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("REAL-TOUCH GATE")
                            .foregroundColor(.black)
                            .font(.system(size: 11, weight: .heavy, design: .rounded))
                            .tracking(1.2)
                        Text("reject claps & voice — bass-only impacts")
                            .foregroundColor(Theme.textSec)
                            .font(.system(size: 9, weight: .medium))
                    }
                    Spacer()
                    Toggle("", isOn: $coord.realTouchGateEnabled)
                        .labelsHidden()
                        .toggleStyle(.switch)
                }
                HStack(spacing: 10) {
                    Text(String(format: "live: %.1f", coord.lastBassMidRatio))
                        .font(.system(.caption2, design: .monospaced).bold())
                        .foregroundColor(coord.lastBassMidRatio >= Float(coord.bassThreshold)
                                         ? Color(red: 0.10, green: 0.55, blue: 0.20)
                                         : .black)
                    Text(String(format: "/ thresh %.0f", coord.bassThreshold))
                        .font(.system(.caption2, design: .monospaced))
                        .foregroundColor(Theme.textSec)
                    Spacer()
                    Text(coord.smsAvailable ? "SMS: ON" : "SMS: N/A")
                        .font(.system(.caption2, design: .monospaced).bold())
                        .foregroundColor(coord.smsAvailable
                                         ? Color(red: 0.10, green: 0.55, blue: 0.20)
                                         : Theme.textSec)
                }
                if coord.realTouchGateEnabled {
                    Slider(value: $coord.bassThreshold, in: 1.0...25.0)
                        .accentColor(.black)
                    Text("clap (~8) ←  →  slap (~13)  • lower = more permissive")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundColor(Theme.textSec)
                }
            }
            .padding(12)
            .background(Theme.panel)
            .overlay(Rectangle().stroke(.black, lineWidth: 2.5))
            .brutalShadow(offset: 3)

            HStack {
                Text("MICROPHONE")
                    .foregroundColor(.black)
                    .font(.system(size: 11, weight: .heavy, design: .rounded))
                    .tracking(1.2)
                Spacer()
                Button(action: {
                    if coord.listening { coord.stopListening() } else { coord.startListening() }
                }) {
                    Text(coord.listening ? "STOP" : "START")
                        .font(.system(size: 11, weight: .heavy, design: .rounded))
                        .padding(.horizontal, 12).padding(.vertical, 5)
                        .background(coord.listening ? Color(red: 0.92, green: 0.30, blue: 0.30)
                                                    : Color(red: 0.55, green: 0.85, blue: 0.50))
                        .overlay(Rectangle().stroke(.black, lineWidth: 2))
                        .foregroundColor(.black)
                        .brutalShadow(offset: 3)
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 10) {
                Button(action: coord.resetEverything) {
                    HStack {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 11, weight: .heavy))
                        Text("RESET MOOD")
                            .font(.system(size: 11, weight: .heavy, design: .rounded))
                            .tracking(1.2)
                    }
                    .padding(.horizontal, 12).padding(.vertical, 7)
                    .background(Theme.panel)
                    .overlay(Rectangle().stroke(.black, lineWidth: 2))
                    .foregroundColor(.black)
                    .brutalShadow(offset: 3)
                }
                .buttonStyle(.plain)
                Button(action: { showStats = true }) {
                    HStack {
                        Image(systemName: "chart.bar.fill")
                            .font(.system(size: 11, weight: .heavy))
                        Text("STATS")
                            .font(.system(size: 11, weight: .heavy, design: .rounded))
                            .tracking(1.2)
                    }
                    .padding(.horizontal, 12).padding(.vertical, 7)
                    .background(Theme.primary(for: coord.personalityID))
                    .overlay(Rectangle().stroke(.black, lineWidth: 2))
                    .foregroundColor(.black)
                    .brutalShadow(offset: 3)
                }
                .buttonStyle(.plain)
            }

            // Design mode toggle
            HStack {
                Text("DESIGN")
                    .foregroundColor(.black)
                    .font(.system(size: 11, weight: .heavy, design: .rounded))
                    .tracking(1.2)
                Spacer()
                HStack(spacing: 0) {
                    designButton("BRUTAL", id: "brutal")
                    designButton("HER", id: "her")
                }
                .overlay(Rectangle().stroke(.black, lineWidth: 2))
                .brutalShadow(offset: 3)
            }

            // Talk-back toggle — lets the character argue with you
            HStack {
                VStack(alignment: .leading, spacing: 1) {
                    Text("TALK-BACK")
                        .foregroundColor(.black)
                        .font(.system(size: 11, weight: .heavy, design: .rounded))
                        .tracking(1.2)
                    Text("listens after every line")
                        .foregroundColor(Theme.textSec)
                        .font(.system(size: 9, weight: .medium))
                }
                Spacer()
                Toggle("", isOn: $coord.talkbackEnabled)
                    .labelsHidden()
                    .toggleStyle(.switch)
            }

            // Camera gate — character only reacts when you're at the laptop
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("CAMERA GATE")
                            .foregroundColor(.black)
                            .font(.system(size: 11, weight: .heavy, design: .rounded))
                            .tracking(1.2)
                        Text("only react when you're in frame")
                            .foregroundColor(Theme.textSec)
                            .font(.system(size: 9, weight: .medium))
                    }
                    Spacer()
                    Toggle("", isOn: $coord.cameraGateEnabled)
                        .labelsHidden()
                        .toggleStyle(.switch)
                }
                if coord.cameraGateEnabled {
                    HStack(spacing: 10) {
                        CameraPreview(session: coord.faceDetector.session)
                            .frame(width: 120, height: 80)
                            .background(Color.black)
                            .overlay(Rectangle().stroke(.black, lineWidth: 2))
                            .compositingGroup()
                            .shadow(color: .black, radius: 0, x: 3, y: 3)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(coord.faceDetector.hasFace ? "● OPEN" : "○ CLOSED")
                                .foregroundColor(coord.faceDetector.hasFace
                                                 ? Theme.moodColor(0)
                                                 : Theme.moodColor(4))
                                .font(.system(size: 12, weight: .black, design: .rounded))
                                .tracking(1.2)
                            Text(coord.faceDetector.hasFace ? "you're here" : "looking away")
                                .foregroundColor(Theme.textSec)
                                .font(.system(size: 10, weight: .medium))
                            Spacer()
                        }
                        Spacer()
                    }
                }
            }

            HStack {
                Spacer()
                Text("smallest.ai · lightning v3.1")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundColor(Theme.textTert)
                Spacer()
            }
            .padding(.top, 6)
            }
            .padding(20)
        }
        .frame(width: 360, height: 560)
        .background(Theme.bg)
        .sheet(isPresented: $showStats) {
            StatsSheet(stats: coord.stats)
        }
    }
}

// MARK: - VoicePickerCell
//
// Compact cell for the Settings → Voices grid. Body of the cell switches
// the active personality; the corner star toggles whether this voice is
// pinned to the main-screen favorites row.
private struct VoicePickerCell: View {
    let id: String
    let label: String
    let isSelected: Bool
    let isPinned: Bool
    let onSelect: () -> Void
    let onPin: () -> Void

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Button(action: onSelect) {
                VStack(spacing: 4) {
                    Circle()
                        .fill(Theme.primary(for: id))
                        .frame(width: 14, height: 14)
                        .overlay(Circle().stroke(.black, lineWidth: 1.2))
                        .padding(.top, 8)
                    Text(label)
                        .font(.system(size: 9.5, weight: .heavy, design: .rounded))
                        .foregroundColor(.black)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .padding(.horizontal, 4)
                        .padding(.bottom, 8)
                }
                .frame(maxWidth: .infinity, minHeight: 56)
                .background(Rectangle().fill(isSelected
                                             ? Theme.primary(for: id)
                                             : Theme.panel))
                .overlay(Rectangle().stroke(.black, lineWidth: isSelected ? 2.5 : 2))
                .brutalShadow(offset: isSelected ? 3 : 2, color: .black)
            }
            .buttonStyle(.plain)

            // Pin toggle in the top-right corner.
            Button(action: onPin) {
                Text(isPinned ? "★" : "☆")
                    .font(.system(size: 14, weight: .black))
                    .foregroundColor(isPinned ? .black : Theme.textSec)
                    .frame(width: 22, height: 22)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .offset(x: 4, y: -4)
        }
    }
}
