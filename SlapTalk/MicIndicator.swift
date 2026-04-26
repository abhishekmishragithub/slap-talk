import SwiftUI

// Neubrutalist mic strip — chunky bars in a bordered tray.
struct MicIndicator: View {
    let listening: Bool
    let level: Float
    @State private var pulse = false

    var body: some View {
        HStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(listening ? Color(red: 0.45, green: 0.85, blue: 0.55)
                                    : Color(white: 0.55))
                    .frame(width: 10, height: 10)
                    .overlay(Circle().stroke(.black, lineWidth: 1.5))
                if listening {
                    Circle()
                        .stroke(Color.black.opacity(0.55), lineWidth: 1.5)
                        .frame(width: 22, height: 22)
                        .scaleEffect(pulse ? 1.15 : 0.6)
                        .opacity(pulse ? 0 : 0.7)
                        .animation(.easeOut(duration: 1.4)
                            .repeatForever(autoreverses: false), value: pulse)
                }
            }
            .frame(width: 22, height: 22)
            .onAppear { pulse = true }

            Text(listening ? "LISTENING" : "MUTED")
                .font(.system(size: 10, weight: .black, design: .rounded))
                .tracking(1.4)
                .foregroundColor(.black)
                .frame(width: 78, alignment: .leading)

            // Chunky bar level meter
            GeometryReader { geo in
                let bars = 16
                let active = Int(min(1.0, CGFloat(level) * 4) * CGFloat(bars))
                let barWidth = (geo.size.width - CGFloat(bars-1) * 3) / CGFloat(bars)
                HStack(alignment: .center, spacing: 3) {
                    ForEach(0..<bars, id: \.self) { i in
                        let on = i < active
                        let h: CGFloat = on ? CGFloat(6 + (i % 3) * 4) : 4
                        Rectangle()
                            .fill(on
                                ? (i > bars * 3/4 ? Color(red: 0.92, green: 0.30, blue: 0.30)
                                   : i > bars / 2 ? Color(red: 0.99, green: 0.78, blue: 0.20)
                                   : Color(red: 0.55, green: 0.85, blue: 0.50))
                                : Color(white: 0.88))
                            .frame(width: barWidth, height: h)
                    }
                }
                .frame(maxHeight: .infinity, alignment: .center)
            }
            .frame(height: 18)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Theme.panel)
        .overlay(Rectangle().stroke(.black, lineWidth: 2.5))
        .brutalShadow(offset: 3)
    }
}
