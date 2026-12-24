import SwiftUI

/// "Layers": which highlight is on, and what is shown on the photo.
struct HoldEditorLayersSheet: View {
    @Bindable var session: HoldEditorSession

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: BWSpace.m) {
                header
                title("Highlight")
                choice("Nothing", key: nil)
                ForEach(session.highlights, id: \.key) { highlight in
                    choice(
                        highlight.name, key: highlight.key, about: highlight.isEmpty ? highlight.nothing : highlight.about,
                        count: highlight.count, isEmpty: highlight.isEmpty)
                }
                title("Show on the photo")
                HoldLayerSwitch(title: "Outlines", isOn: $session.layers.outlines)
                HoldLayerSwitch(title: "Hold names", isOn: $session.layers.names)
                if session.notFoundCount > 0 {
                    HoldLayerSwitch(title: "Holds not found again", count: session.notFoundCount, isOn: $session.layers.notFound)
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

    private func title(_ text: String) -> some View {
        Text(text).bwFont(.secondary).foregroundStyle(.bwTextHeading).padding(.top, BWSpace.m)
            .accessibilityAddTraits(.isHeader)
    }

    private func choice(
        _ name: String, key: HighlightKey?, about: String? = nil, count: Int? = nil, isEmpty: Bool = false
    ) -> some View {
        let isOn = session.highlight.key == key
        return Button {
            session.show(key)
            dismiss()
        } label: {
            HStack(spacing: BWSpace.m) {
                Image(systemName: isOn ? "largecircle.fill.circle" : "circle")
                    .foregroundStyle(isOn ? Color.bwAccent : .bwTextSecondary)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 0) {
                    Text(name).bwFont(.body).foregroundStyle(isEmpty ? Color.bwTextSecondary : .bwTextHeading)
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
        .disabled(isEmpty)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
