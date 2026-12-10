import SwiftUI

/// The links between the two shown panels, numbered: Show puts the number on both holds, Break link asks first.
struct PanelLinkList: View {
    let model: PanelLinkModel

    @State private var breaking: HoldLinkPair?

    var body: some View {
        let between = model.between
        let doubles = model.doubles
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Text(PanelLinkText.existing(between.count))
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
            ForEach(Array(between.enumerated()), id: \.element) { index, pair in
                HStack(spacing: BWSpace.m) {
                    Text("Link \(index + 1)" + (doubles.contains(pair.a) || doubles.contains(pair.b) ? " · two links to one photo" : ""))
                        .bwFont(.secondary)
                        .foregroundStyle(.bwText)
                    Spacer()
                    Button("Show") { model.show(pair) }
                        .buttonStyle(BWSecondaryButtonStyle(compact: true))
                    Button("Break link", role: .destructive) { breaking = pair }
                        .buttonStyle(BWSecondaryButtonStyle(compact: true))
                        .disabled(model.isBusy)
                }
            }
        }
        .confirmationDialog(PanelLinkText.breakQuestion, isPresented: Binding(
            get: { breaking != nil }, set: { if !$0 { breaking = nil } }), titleVisibility: .visible) {
            Button("Break link", role: .destructive) {
                if let pair = breaking {
                    Task { await model.breakLink(pair) }
                }
            }
            Button("Cancel", role: .cancel) {}
        }
    }
}
