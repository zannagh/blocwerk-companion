import SwiftUI

/// Attempt, Send and Flash, as the web's attempt bar: three equal buttons, always available. At the accessibility text
/// sizes they stand below each other, where a third of the width has no room for the word.
struct AttemptBar: View {
    /// What the go is logged on, for VoiceOver.
    var climb = "this boulder"
    /// VoiceOver's hint in place of "Logs a … on …", where a tap logs nothing.
    var hint: String?
    let log: (AscentType) -> Void

    @Environment(\.dynamicTypeSize) private var textSize
    @ScaledMetric(relativeTo: .body) private var largeSymbol: CGFloat = 16

    var body: some View {
        bar {
            button(.attempt, "Attempt", symbol: "minus.circle", colour: .bwLabelTry)
            button(.send, "Send", symbol: "checkmark.circle", colour: .bwLabelSend)
            button(.flash, "Flash", symbol: "bolt", colour: .bwLabelFlash)
        }
    }

    private var isLarge: Bool { textSize.isAccessibilitySize }

    private var bar: AnyLayout {
        isLarge ? AnyLayout(VStackLayout(spacing: BWSpace.m)) : AnyLayout(HStackLayout(spacing: BWSpace.m))
    }

    /// Tight beside each other, so that "Attempt" keeps clear of its edges on a small iPhone. Larger text goes under the symbol, where all three labels fit in one size.
    private var layout: AnyLayout {
        textSize > .large && !isLarge
            ? AnyLayout(VStackLayout(spacing: BWSpace.xxs))
            : AnyLayout(HStackLayout(spacing: isLarge ? BWSpace.m : BWSpace.xxs))
    }

    private func button(_ type: AscentType, _ title: String, symbol: String, colour: Color) -> some View {
        Button { log(type) } label: {
            layout {
                Image(systemName: symbol).font(.system(size: isLarge ? largeSymbol : 16, weight: .semibold)).frame(minHeight: 24)
                Text(title).bwFont(.button).lineLimit(1).minimumScaleFactor(0.8)
            }
            .foregroundStyle(colour)
            .padding(.horizontal, BWSpace.xs)
            .padding(.vertical, BWSpace.m)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.card))
            .overlay { RoundedRectangle(cornerRadius: BWRadius.card).strokeBorder(.bwBorder, lineWidth: 2) }
            .contentShape(.rect)
        }
        // Fires on a tap only: a swipe across the bar (or back from the screen's edge) logs nothing.
        .buttonStyle(.steadyTap)
        .accessibilityHint(hint ?? "Logs a \(title.lowercased()) on \(climb)")
    }
}
