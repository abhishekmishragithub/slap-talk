import SwiftUI

// Comic-panel speech bubble — thick black border + hard offset shadow.
struct Caption: View {
    let text: String
    let personalityID: String
    let mood: Mood
    var isAwaitingResponse: Bool = false

    @State private var displayedText: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Text(isAwaitingResponse ? "LISTENING" : "SAID")
                    .font(.system(size: 9.5, weight: .black, design: .rounded))
                    .foregroundColor(.black)
                    .tracking(1.6)
                Circle()
                    .fill(isAwaitingResponse
                          ? Color(red: 0.92, green: 0.30, blue: 0.30)
                          : Theme.primary(for: personalityID))
                    .frame(width: 10, height: 10)
                    .overlay(Circle().stroke(.black, lineWidth: 1.5))
                if isAwaitingResponse {
                    Text("say something to argue back")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(Theme.textSec)
                        .italic()
                }
                Spacer()
            }
            Text(displayedText)
                .font(.system(size: 13, weight: .medium, design: .serif))
                .italic()
                .foregroundColor(.black)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .lineLimit(3)
                .minimumScaleFactor(0.9)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.panel)
        .overlay(Rectangle().stroke(.black, lineWidth: 3))
        .brutalShadow(offset: 5)
        .onAppear { displayedText = text }
        .onChange(of: text) { _, newValue in
            withAnimation(.easeInOut(duration: 0.2)) {
                displayedText = newValue
            }
        }
    }
}
