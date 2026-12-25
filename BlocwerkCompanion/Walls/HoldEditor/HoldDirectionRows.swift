import SwiftUI

/// The picked hold's pull direction and, for a hand hold, its squeeze: whether they are set, and how to set or clear them.
struct HoldDirectionRows: View {
    let hold: EditedHold
    let session: HoldEditorSession

    var body: some View {
        row(.pull)
        if !hold.isFoot {
            row(.squeeze)
        }
    }

    private func row(_ direction: HoldDirection) -> some View {
        let isSet = hold[keyPath: direction.key] != nil
        return VStack(alignment: .leading, spacing: BWSpace.s) {
            HStack(alignment: .firstTextBaseline) {
                Text(direction.title).bwFont(.secondary).foregroundStyle(.bwText)
                Spacer()
                Text(isSet ? "Set" : "Not set").bwFont(.secondary).foregroundStyle(.bwTextSecondary)
            }
            .accessibilityElement(children: .combine)
            .accessibilityHint(hint(direction))
            ViewThatFits(in: .horizontal) {
                HStack(spacing: BWSpace.m) { buttons(direction, isSet, BWSecondaryButtonStyle(compact: true)) }
                VStack(spacing: BWSpace.m) { buttons(direction, isSet, BWSecondaryButtonStyle(fullWidth: true)) }
            }
        }
    }

    @ViewBuilder
    private func buttons(_ direction: HoldDirection, _ isSet: Bool, _ style: BWSecondaryButtonStyle) -> some View {
        let name = direction.title.lowercased()
        Button(isSet ? "Change" : "Set") { session.startDirectionPick(direction) }
            .buttonStyle(style)
            .accessibilityLabel("\(isSet ? "Change" : "Set") \(name)")
            .accessibilityHint(hint(direction))
        if isSet {
            Button("Clear") { session.model.change(hold.id) { $0[keyPath: direction.key] = nil } }
                .buttonStyle(style)
                .accessibilityLabel("Clear \(name)")
        }
    }

    /// The pull has buttons of its own for VoiceOver; the squeeze has none.
    private func hint(_ direction: HoldDirection) -> String {
        direction == .squeeze ? "Set by dragging across the hold on the photo" : ""
    }
}
