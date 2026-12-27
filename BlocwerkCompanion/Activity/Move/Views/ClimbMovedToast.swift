import SwiftUI

/// The pill after a move: the instance's message as it is, "Undo", and a close ×.
struct ClimbMovedToast: View {
    let message: String
    /// Nil once Undo was used: the line is then the answer to it.
    let undo: (() -> Void)?
    let close: () -> Void

    var body: some View {
        // At the largest text sizes the message gets the width and the buttons stand under it.
        ViewThatFits(in: .horizontal) {
            HStack(spacing: BWSpace.xl) { text; actions }
            VStack(alignment: .leading, spacing: 0) {
                text.padding(.top, BWSpace.m)
                HStack(spacing: BWSpace.xl) { Spacer(minLength: 0); actions }
            }
        }
        .padding(.vertical, BWSpace.s)
        .padding(.leading, BWSpace.xxl)
        .padding(.trailing, BWSpace.s)
        .background(.bwTopBarBg, in: .rect(cornerRadius: BWRadius.card))
        // The fill is as dark as the dark page: an edge keeps the pill apart from it.
        .overlay { RoundedRectangle(cornerRadius: BWRadius.card).strokeBorder(.white.opacity(0.22), lineWidth: 1) }
        .bwShadow(.lg)
        .padding(BWSpace.xxl)
        .accessibilityElement(children: .contain)
    }

    private var text: some View {
        Text(message)
            .bwFont(.secondary)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var actions: some View {
        HStack(spacing: BWSpace.xl) {
            if let undo {
                Button("Undo", action: undo)
                    .bwFont(.secondary)
                    .underline()
                    .foregroundStyle(.white)
                    .frame(minHeight: 44)
            }
            Button("Close", systemImage: "xmark", action: close)
                .labelStyle(.iconOnly)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .contentShape(.rect)
        }
    }
}
