import SwiftUI

/// "Layers": which highlight is on, and what is shown on the photo.
struct HoldEditorLayersSheet: View {
    @Bindable var session: HoldEditorSession

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: BWSpace.xxl) {
                VStack(alignment: .leading, spacing: BWSpace.s) {
                    header
                    Text(HoldEditorText.holdCount(session.countedHolds)).bwFont(.small).foregroundStyle(.bwTextSecondary)
                }
                section("Highlight") {
                    choice("Nothing", key: nil)
                    ForEach(session.highlights, id: \.key) { highlight in
                        choice(
                            highlight.name, key: highlight.key, about: highlight.isEmpty ? highlight.nothing : highlight.about,
                            count: highlight.pending == nil ? highlight.count : nil, isEmpty: highlight.isEmpty)
                    }
                }
                section("Show on the photo") {
                    HoldLayerSwitch(title: "Outlines", isOn: $session.layers.outlines)
                    HoldLayerSwitch(title: "Hold names", isOn: $session.layers.names)
                    if session.model.holds.contains(where: { $0.pull != nil || $0.squeeze != nil }) {
                        HoldLayerSwitch(title: "Pull directions", isOn: $session.layers.pulls)
                    }
                    if session.sharpPicture != nil {
                        HoldLayerSwitch(title: "Sharp picture", isOn: $session.layers.sharp)
                    }
                    if session.model.offers.boulders {
                        HoldLayerSwitch(title: "Heat map", isOn: Binding(get: { session.layers.heat }, set: { session.showHeat($0) }))
                    }
                    if session.notFoundCount > 0 {
                        HoldLayerSwitch(title: "Holds not found again", count: session.notFoundCount, isOn: $session.layers.notFound)
                    }
                }
            }
            .padding(BWSpace.xxl)
        }
        .presentationDetents([.medium, .large])
        // The photo below would shine through and make the small lines hard to read.
        .presentationBackground(.bwBgSurface)
    }

    private var header: some View {
        HStack {
            Text("Layers").bwFont(.sectionTitle).foregroundStyle(.bwTextHeading).accessibilityAddTraits(.isHeader)
            Spacer()
            Button { dismiss() } label: {
                Image(systemName: "xmark").frame(width: 44, height: 44).contentShape(.rect)
            }
            .buttonStyle(HoldEditorIconStyle())
            .accessibilityLabel("Close")
        }
    }

    private func section(_ title: String, @ViewBuilder rows: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Text(title).bwFont(.overline).foregroundStyle(.bwTextSecondary).accessibilityAddTraits(.isHeader)
            rows()
        }
    }

    private func choice(
        _ name: String, key: HighlightKey?, about: String? = nil, count: Int? = nil, isEmpty: Bool = false
    ) -> some View {
        let isOn = session.highlight.key == key
        // While a merge or split is under way the highlight waits; what is shown on the photo can still be switched.
        let isOff = isEmpty || session.isToolBusy
        return Button {
            session.show(key)
            dismiss()
        } label: {
            HStack(spacing: BWSpace.m) {
                Image(systemName: isOn ? "largecircle.fill.circle" : "circle")
                    .foregroundStyle(isOn ? Color.bwAccent : .bwTextSecondary)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 0) {
                    Text(name).bwFont(.body).foregroundStyle(isOff ? Color.bwTextSecondary : .bwTextHeading)
                    if let about {
                        Text(about).bwFont(.small).foregroundStyle(.bwTextSecondary)
                    }
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                if let count {
                    Text("\(count)").bwFont(.body).monospacedDigit().foregroundStyle(.bwTextSecondary)
                }
            }
            .frame(minHeight: 44)
        }
        .buttonStyle(.bwRow)
        .disabled(isOff)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
