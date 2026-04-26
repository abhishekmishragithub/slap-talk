import SwiftUI

// Neubrutalist mood meter — six chunky colored blocks with thick black
// borders. Filled blocks pop forward with a hard offset shadow.
struct MoodMeter: View {
    let mood: Mood
    let slapCount: Int

    private var fillSegments: Int {
        switch mood {
        case .chill:      return 1
        case .annoyed:    return 2
        case .frustrated: return 3
        case .angry:      return 4
        case .enraged:    return 5
        case .quit:       return 6
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("MOOD")
                    .font(.system(size: 11, weight: .black, design: .rounded))
                    .foregroundColor(.black)
                    .tracking(1.5)
                Spacer()
                Text(mood.label.uppercased())
                    .font(.system(size: 11, weight: .heavy, design: .rounded))
                    .foregroundColor(.black)
                    .tracking(1)
                    .contentTransition(.opacity)
                Text("·")
                    .foregroundColor(.black.opacity(0.4))
                Text("\(slapCount) slap\(slapCount == 1 ? "" : "s")")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(.black.opacity(0.6))
            }

            HStack(spacing: 6) {
                ForEach(0..<6, id: \.self) { i in
                    let on = i < fillSegments
                    Rectangle()
                        .fill(on ? Theme.moodColor(i) : Theme.panel)
                        .frame(height: 18)
                        .overlay(Rectangle().stroke(.black, lineWidth: 2))
                        .brutalShadow(offset: on ? 3 : 0)
                        .offset(x: on ? -0.5 : 0, y: on ? -0.5 : 0)
                        .animation(.spring(response: 0.4, dampingFraction: 0.7),
                                   value: on)
                }
            }
        }
    }
}
