import SwiftUI

/// The switch of the highlight "Changes" with the number of changed holds, as an addition to a floating button's look.
/// Only where the last update left something to look at.
struct HoldHighlightButton: View {
    let session: HoldEditorSession

    private var count: Int {
        session.changeCounts.values.reduce(0, +)
    }

    var body: some View {
        if count > 0, !session.isToolBusy {
            let isOn = session.isHighlighting
            Button {
                if isOn {
                    session.highlight.stop()
                } else {
                    session.highlight.start()
                }
            } label: {
                Image(systemName: "clock.arrow.circlepath")
                    .font(.system(size: 18, weight: .semibold))
                    .frame(width: 48, height: 48)
                    .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.card))
                    .overlay(alignment: .topTrailing) { badge }
            }
            .buttonStyle(.plain)
            .foregroundStyle(isOn ? Color.bwAccent : .bwTextSecondary)
            .accessibilityLabel("Changes since the last update")
            .accessibilityValue(count == 1 ? "1 hold" : "\(count) holds")
            .accessibilityAddTraits(isOn ? .isSelected : [])
        }
    }

    private var badge: some View {
        Text("\(count)")
            .bwFont(.caption).fontWeight(.bold).monospacedDigit()
            .foregroundStyle(.bwOnAccent)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(.bwAccent, in: .capsule)
            .dynamicTypeSize(...DynamicTypeSize.large)
            .fixedSize()
            .offset(x: 6, y: -6)
    }
}
