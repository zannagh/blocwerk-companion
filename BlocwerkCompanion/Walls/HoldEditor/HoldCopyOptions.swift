import SwiftUI

/// The Copy tool's options: what is copied, and from which hold.
struct HoldCopyOptions: View {
    let session: HoldEditorSession

    var body: some View {
        Menu {
            ForEach(LookPart.allCases.filter { $0 != .product || (session.model.takesDirections && session.model.offers.products) }, id: \.self) { part in
                Toggle(part.title, isOn: ticks(part))
            }
        } label: {
            HStack(spacing: BWSpace.xs) {
                Text("What to copy")
                Image(systemName: "chevron.up.chevron.down").imageScale(.small)
            }
            .bwFont(.compactButton)
            .foregroundStyle(.bwTextHeading)
            .frame(minHeight: 44)
            .contentShape(.rect)
        }
        .menuActionDismissBehavior(.disabled)
        .accessibilityLabel("What to copy")
        .accessibilityValue(HoldEditorText.ticked(session.copiedParts))
        HoldOptionsHint(text: HoldEditorText.copyHint(session.copiedParts, source: session.lookSource))
        if session.lookSource != nil {
            Button("Again") { session.copiedHoldId = nil }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
                .accessibilityLabel("Pick another hold to copy from")
        }
    }

    private func ticks(_ part: LookPart) -> Binding<Bool> {
        Binding(
            get: { session.copiedParts.contains(part) },
            set: { isOn in
                if isOn {
                    session.copiedParts.insert(part)
                } else {
                    session.copiedParts.remove(part)
                }
            })
    }
}
