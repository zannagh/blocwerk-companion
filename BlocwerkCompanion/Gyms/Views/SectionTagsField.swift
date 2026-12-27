import SwiftUI

/// The boulder form's styles and hold types: the gym's word, or what a climber says about a boulder they add.
struct SectionTagsField: View {
    @Binding var form: SectionBoulderForm

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Text(form.tagger == .gym ? "What it is like" : "What is it like? Three at most.")
                .bwFont(.button)
                .foregroundStyle(.bwTextHeading)
                .accessibilityAddTraits(.isHeader)
            FlowRow(spacing: BWSpace.m) {
                ForEach(SectionTag.ordered(SectionTag.all + Array(form.tags))) { chip($0) }
            }
        }
    }

    private func chip(_ tag: SectionTag) -> some View {
        let isOn = form.tags.contains(tag)
        return Button { form.toggle(tag) } label: {
            StyleChipFace(text: tag.name, icon: tag.icon, look: isOn ? .on : .off)
        }
        .buttonStyle(.plain)
        .disabled(form.tagsAreFull && !isOn)
        .accessibilityHint(tag.description)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
