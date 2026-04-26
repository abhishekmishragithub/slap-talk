import SwiftUI

struct PersonalityCard: View {
    let id: String
    let label: String
    let subtitle: String
    let isSelected: Bool
    let action: () -> Void

    // Short, single-line fallback so the card never wraps awkwardly.
    private var shortSubtitle: String {
        switch id {
        case "peter":        return "cartoon dad"
        case "stewie":       return "evil baby"
        case "sergeant":     return "hype coach"
        case "trump":        return "tremendous"
        case "ramsay":       return "it's RAW"
        case "freeman":      return "narrator"
        case "rogan":        return "have you tried"
        case "attenborough": return "nature doc"
        case "walterwhite":  return "say my name"
        default:             return subtitle
        }
    }

    var body: some View {
        Button(action: action) {
            VStack(spacing: 5) {
                Circle()
                    .fill(Theme.primary(for: id))
                    .frame(width: 18, height: 18)
                    .overlay(Circle().stroke(.black, lineWidth: 1.5))
                    .padding(.top, 10)

                Text(label)
                    .font(.system(size: 11.5, weight: .heavy, design: .rounded))
                    .foregroundColor(.black)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)

                Text(shortSubtitle)
                    .font(.system(size: 9, weight: .medium))
                    .foregroundColor(Theme.textSec)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .padding(.bottom, 10)
            }
            .frame(maxWidth: .infinity, minHeight: 96)
            // Solid backgrounds so the brutal shadow can't bleed through a
            // translucent fill. Selected cards get a fully opaque tinted
            // panel using primary color mixed toward white.
            .background(
                Rectangle().fill(
                    isSelected
                        ? Theme.primary(for: id)
                        : Theme.panel
                )
            )
            .overlay(Rectangle().stroke(.black, lineWidth: isSelected ? 3 : 2.5))
            .brutalShadow(offset: isSelected ? 5 : 3, color: .black)
        }
        .buttonStyle(.plain)
        .animation(.spring(response: 0.25, dampingFraction: 0.7), value: isSelected)
    }
}
