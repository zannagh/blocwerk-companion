import SwiftUI

/// With more than two live panels: which panel each photo shows. A panel shown on one side cannot be chosen on the other.
struct PanelLinkPicker: View {
    let model: PanelLinkModel

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            row("First photo", side: .left)
            row("Second photo", side: .right)
        }
    }

    private func row(_ title: String, side: PanelLinkModel.Side) -> some View {
        let other = model.panel(side == .left ? .right : .left)?.id
        return HStack(spacing: BWSpace.m) {
            Text(title).bwFont(.small).foregroundStyle(.bwTextSecondary)
            Menu(model.panel(side).map(PanelLinkText.panelName) ?? "Choose") {
                ForEach(model.panels, id: \.self) { panel in
                    Button(PanelLinkText.panelName(panel)) { Task { await model.choose(panel, on: side) } }
                        .disabled(panel.id == other || panel.id == model.panel(side)?.id)
                }
            }
            .buttonStyle(BWSecondaryButtonStyle(compact: true))
            .disabled(model.isBusy)
        }
    }
}
