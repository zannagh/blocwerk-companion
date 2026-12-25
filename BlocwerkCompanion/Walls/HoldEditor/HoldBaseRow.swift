import SwiftUI

/// What the picked hold sits on, and the two ways to change it.
struct HoldBaseRow: View {
    let hold: EditedHold
    let session: HoldEditorSession

    private var model: HoldEditorModel {
        session.model
    }

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            HStack(alignment: .firstTextBaseline) {
                Text("Sits on").bwFont(.secondary).foregroundStyle(.bwText)
                Spacer()
                Text(HoldEditorText.base(hold, lower: model.base(of: hold)))
                    .bwFont(.secondary)
                    .foregroundStyle(.bwTextSecondary)
                    .multilineTextAlignment(.trailing)
            }
            .accessibilityElement(children: .combine)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: BWSpace.m) { buttons(BWSecondaryButtonStyle(compact: true)) }
                VStack(spacing: BWSpace.m) { buttons(BWSecondaryButtonStyle(fullWidth: true)) }
            }
            let above = HoldPile(model.holds).above(hold.id).count
            if above > 0 {
                Text(above == 1 ? "1 hold sits on it." : "\(above) holds sit on it.")
                    .bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
        }
    }

    @ViewBuilder
    private func buttons(_ style: BWSecondaryButtonStyle) -> some View {
        Button("Put on another hold") { session.startBasePick() }
            .buttonStyle(style)
        if hold.base != .wall {
            Button("Not on a hold") { model.change(hold.id) { $0.base = .wall } }
                .buttonStyle(style)
        }
    }
}
