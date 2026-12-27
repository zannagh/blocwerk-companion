import SwiftUI

/// The filter by one style or hold type, on a section's page and on the gym's map. Nothing without any there.
struct SectionTagPicker: View {
    let tags: [SectionTag]
    @Binding var value: SectionTag?
    /// Under its name in a box, as the map's grades; else beside it, as the list's.
    var isBoxed = false

    var body: some View {
        if tags.isEmpty {
            EmptyView()
        } else if isBoxed {
            VStack(alignment: .leading, spacing: BWSpace.xxs) {
                title
                picker
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .overlay { RoundedRectangle(cornerRadius: BWRadius.md).strokeBorder(.bwBorder) }
            }
        } else {
            HStack(spacing: BWSpace.m) {
                title
                Spacer(minLength: 0)
                picker.fixedSize()
            }
        }
    }

    private var title: some View {
        Text("Style or holds").bwFont(.small).foregroundStyle(.bwTextSecondary).accessibilityHidden(true)
    }

    private var picker: some View {
        Picker("Style or holds", selection: $value) {
            Text("Any").tag(SectionTag?.none)
            group("Styles", tags.filter(\.isStyle))
            group("Hold types", tags.filter { !$0.isStyle })
        }
        .pickerStyle(.menu)
        // Read out with its name and what is picked; a label of its own would drop the second.
        .labelsHidden()
    }

    @ViewBuilder
    private func group(_ name: String, _ tags: [SectionTag]) -> some View {
        if !tags.isEmpty {
            Section(name) {
                ForEach(tags) { Text($0.name).tag(SectionTag?.some($0)) }
            }
        }
    }
}
