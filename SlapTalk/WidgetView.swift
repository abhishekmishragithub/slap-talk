import SwiftUI
import AppKit

// Compact floating widget — picks its skin from the user's design mode so
// it matches the rest of the app. Brutal = cream + thick border + hard
// shadow. Her = warm terracotta + thin-line waveform feel.
struct WidgetView: View {
    @EnvironmentObject var coord: Coordinator
    @State private var pulse = false
    @State private var hovering = false

    private var stateText: String {
        if coord.isQuit         { return "quit — click revive" }
        if coord.isSpeaking     { return "speaking…" }
        if !coord.listening     { return "muted" }
        switch coord.mood {
        case .chill:      return "idle — slap to wake"
        case .annoyed:    return "annoyed"
        case .frustrated: return "frustrated"
        case .angry:      return "angry"
        case .enraged:    return "enraged — careful"
        case .quit:       return "walked off"
        }
    }

    private var personalityColor: Color {
        Theme.primary(for: coord.personalityID)
    }

    var body: some View {
        Group {
            if coord.designMode == "her" {
                herSkin
            } else {
                brutalSkin
            }
        }
        .onHover { hovering = $0 }
        .onAppear { pulse = true }
    }

    // MARK: - Brutal skin: cream + thick black border + hard offset shadow

    private var brutalSkin: some View {
        contentRow(textColor: .black,
                   secondaryTextColor: Color(white: 0.32),
                   dotColor: coord.listening ? personalityColor : Color(white: 0.55))
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .frame(width: 360, height: 100)
            .background(Theme.bgAlt)
            .overlay(Rectangle().stroke(.black, lineWidth: 2.5))
            .compositingGroup()
            .shadow(color: .black, radius: 0, x: 4, y: 4)
            .padding(8)
            .overlay(alignment: .topTrailing) {
                if hovering { closeButton(color: .black.opacity(0.55)) }
            }
    }

    // MARK: - Her skin: warm terracotta, ink text, no border

    private var herSkin: some View {
        let bg: Color = {
            switch coord.personalityID {
            case "peter":    return Color(red: 0.78, green: 0.30, blue: 0.18)
            case "stewie":   return Color(red: 0.72, green: 0.20, blue: 0.28)
            case "sergeant": return Color(red: 0.42, green: 0.46, blue: 0.18)
            default:         return Color(red: 0.78, green: 0.30, blue: 0.18)
            }
        }()
        let ink = Color(red: 0.96, green: 0.92, blue: 0.83)

        return contentRow(textColor: ink,
                          secondaryTextColor: ink.opacity(0.55),
                          dotColor: coord.listening ? ink : ink.opacity(0.4))
            .padding(.horizontal, 18)
            .padding(.vertical, 16)
            .frame(width: 360, height: 100)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(bg)
            )
            .shadow(color: .black.opacity(0.25), radius: 18, y: 6)
            .padding(8)
            .overlay(alignment: .topTrailing) {
                if hovering { closeButton(color: ink.opacity(0.55)) }
            }
    }

    // MARK: - Shared row content

    private func contentRow(textColor: Color,
                            secondaryTextColor: Color,
                            dotColor: Color) -> some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                Circle()
                    .fill(dotColor.opacity(0.4))
                    .frame(width: 16, height: 16)
                    .scaleEffect(pulse ? 1.4 : 0.85)
                    .opacity(pulse ? 0 : 0.55)
                    .animation(.easeOut(duration: 1.6).repeatForever(autoreverses: false),
                               value: pulse)
                Circle().fill(dotColor).frame(width: 8, height: 8)
            }
            .padding(.top, 2)

            VStack(alignment: .leading, spacing: 6) {
                Text(stateText)
                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                    .foregroundColor(textColor)
                    .lineLimit(1)
                Text(coord.lastLineText)
                    .font(.system(size: 13, weight: .regular, design: .serif))
                    .italic()
                    .foregroundColor(secondaryTextColor)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
    }

    private func closeButton(color: Color) -> some View {
        Button(action: closeWidget) {
            Image(systemName: "xmark.circle.fill")
                .font(.system(size: 14))
                .foregroundColor(color)
        }
        .buttonStyle(.plain)
        .padding(14)
    }

    private func closeWidget() {
        for w in NSApplication.shared.windows
            where w.identifier?.rawValue == "widget" {
                w.close()
        }
    }
}
