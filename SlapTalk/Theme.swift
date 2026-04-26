import SwiftUI
import AppKit

// Neubrutalist light theme — warm cream background, thick black borders,
// hard offset shadows, flat saturated personality colors. The voice orb
// is the only soft element: an organic radial gradient that breathes.
enum Theme {
    // Window / page
    static let bg     = Color(red: 0.985, green: 0.945, blue: 0.860)  // warm cream
    static let bgAlt  = Color(red: 1.000, green: 0.975, blue: 0.910)
    static let panel  = Color(red: 1.000, green: 1.000, blue: 1.000)
    static let stroke = Color.black

    // Type
    static let textPri  = Color.black
    static let textSec  = Color(white: 0.32)
    static let textTert = Color(white: 0.52)

    // Per-personality saturated palettes (the orb + the card)
    static func primary(for p: String) -> Color {
        switch p {
        case "peter":        return Color(red: 1.00, green: 0.78, blue: 0.30)  // mustard
        case "stewie":       return Color(red: 1.00, green: 0.62, blue: 0.68)  // pink
        case "sergeant":     return Color(red: 0.74, green: 0.86, blue: 0.42)  // lime
        case "trump":        return Color(red: 1.00, green: 0.50, blue: 0.10)  // hot orange
        case "ramsay":       return Color(red: 0.96, green: 0.30, blue: 0.30)  // hot red
        case "freeman":      return Color(red: 0.55, green: 0.45, blue: 0.85)  // lavender
        case "rogan":        return Color(red: 0.45, green: 0.74, blue: 0.92)  // sky
        case "attenborough": return Color(red: 0.40, green: 0.72, blue: 0.55)  // sage
        case "walterwhite":  return Color(red: 0.40, green: 0.78, blue: 0.92)  // crystal blue
        default:             return Color.gray
        }
    }
    static func accent(for p: String) -> Color {
        switch p {
        case "peter":        return Color(red: 0.96, green: 0.43, blue: 0.18)
        case "stewie":       return Color(red: 0.84, green: 0.16, blue: 0.30)
        case "sergeant":     return Color(red: 0.26, green: 0.46, blue: 0.20)
        case "trump":        return Color(red: 0.85, green: 0.20, blue: 0.10)
        case "ramsay":       return Color(red: 0.70, green: 0.10, blue: 0.10)
        case "freeman":      return Color(red: 0.30, green: 0.20, blue: 0.55)
        case "rogan":        return Color(red: 0.20, green: 0.45, blue: 0.70)
        case "attenborough": return Color(red: 0.18, green: 0.45, blue: 0.32)
        case "walterwhite":  return Color(red: 0.10, green: 0.50, blue: 0.65)
        default:             return Color.gray
        }
    }
    static func deep(for p: String) -> Color {
        switch p {
        case "peter":        return Color(red: 0.55, green: 0.20, blue: 0.05)
        case "stewie":       return Color(red: 0.42, green: 0.05, blue: 0.18)
        case "sergeant":     return Color(red: 0.10, green: 0.18, blue: 0.06)
        case "trump":        return Color(red: 0.45, green: 0.10, blue: 0.05)
        case "ramsay":       return Color(red: 0.40, green: 0.05, blue: 0.05)
        case "freeman":      return Color(red: 0.15, green: 0.08, blue: 0.30)
        case "rogan":        return Color(red: 0.05, green: 0.20, blue: 0.40)
        case "attenborough": return Color(red: 0.05, green: 0.25, blue: 0.15)
        case "walterwhite":  return Color(red: 0.02, green: 0.25, blue: 0.35)
        default:             return Color.black
        }
    }

    // Mood block colors
    static func moodColor(_ index: Int) -> Color {
        switch index {
        case 0: return Color(red: 0.62, green: 0.86, blue: 0.50)  // green
        case 1: return Color(red: 0.99, green: 0.92, blue: 0.30)  // yellow
        case 2: return Color(red: 1.00, green: 0.74, blue: 0.20)  // amber
        case 3: return Color(red: 0.98, green: 0.51, blue: 0.20)  // orange
        case 4: return Color(red: 0.92, green: 0.30, blue: 0.30)  // red
        case 5: return Color(red: 0.45, green: 0.10, blue: 0.18)  // dark red
        default: return Color.gray
        }
    }
}

// MARK: - Brutalist drop-shadow modifier
//
// IMPORTANT: SwiftUI's `.shadow` renders a shadow under every drawn pixel,
// including text glyphs. That makes uppercase/heavy text look "stroked"
// or "double-rendered" because each letter casts its own offset shadow.
// `.compositingGroup()` flattens the View to a single layer first, so the
// shadow is cast by the whole shape (panel + border) — never the text inside.
extension View {
    func brutalShadow(offset: CGFloat = 5, color: Color = .black) -> some View {
        self
            .compositingGroup()
            .shadow(color: color, radius: 0, x: offset, y: offset)
    }

    /// Border-and-shadow box wrapper for chunky panels.
    func brutalBox(cornerRadius: CGFloat = 14,
                   borderWidth: CGFloat = 3,
                   shadowOffset: CGFloat = 5) -> some View {
        self
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(Color.black, lineWidth: borderWidth)
            )
            .brutalShadow(offset: shadowOffset)
    }
}
