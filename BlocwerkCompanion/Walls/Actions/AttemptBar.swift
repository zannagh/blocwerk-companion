import SwiftUI

/// Attempt, Send and Flash, as the web's attempt bar: three equal buttons, always available.
struct AttemptBar: View {
    /// What the go is logged on, for VoiceOver.
    var climb = "this boulder"
    let log: (AscentType) -> Void

    var body: some View {
        HStack(spacing: BWSpace.l) {
            button(.attempt, "Attempt", symbol: "minus.circle", colour: .bwLabelTry)
            button(.send, "Send", symbol: "checkmark.circle", colour: .bwLabelSend)
            button(.flash, "Flash", symbol: "bolt", colour: .bwLabelFlash)
        }
    }

    private func button(_ type: AscentType, _ title: String, symbol: String, colour: Color) -> some View {
        Button { log(type) } label: {
            HStack(spacing: BWSpace.s) {
                Image(systemName: symbol).font(.system(size: 20, weight: .semibold))
                Text(title).bwFont(.button).lineLimit(1).minimumScaleFactor(0.8)
            }
            .foregroundStyle(colour)
            .padding(.horizontal, BWSpace.m)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.card))
            .overlay { RoundedRectangle(cornerRadius: BWRadius.card).strokeBorder(.bwBorder, lineWidth: 2) }
            .contentShape(.rect)
        }
        // Fires on a tap only: a swipe across the bar (or back from the screen's edge) logs nothing.
        .buttonStyle(.steadyTap)
        .accessibilityHint("Logs a \(title.lowercased()) on \(climb)")
    }
}
