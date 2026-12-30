import SwiftUI

/// "What the gym shows", for the people who run it: which of the tags climbers named are hidden from everybody.
struct SectionStylesShown: View {
    let detail: SectionBoulderDetail
    let model: SectionStylesModel
    let setHidden: (Bool, SectionTag) -> Void

    @State private var isOpen = false

    var body: some View {
        DisclosureGroup(isExpanded: $isOpen) {
            VStack(alignment: .leading, spacing: BWSpace.m) {
                Text("Hidden ones are not shown to anybody. To name one yourself, edit the boulder.")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
                ForEach(model.voted(detail)) { tag in
                    row(tag.name, "Hide", spoken: "Hide \(tag.name)") { setHidden(true, tag) }
                }
                ForEach(SectionTag.ordered(model.hidden(detail))) { tag in
                    row("\(tag.name) (hidden)", "Show again", spoken: "Show \(tag.name) again") { setHidden(false, tag) }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, BWSpace.m)
        } label: {
            Text("What the gym shows")
                .bwFont(.button)
                .foregroundStyle(.bwTextHeading)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        }
        .tint(.bwTextSecondary)
    }

    /// Side by side where it fits, else one below the other.
    private func row(_ name: String, _ label: String, spoken: String, act: @escaping () -> Void) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: BWSpace.m) {
                parts(name, label, spoken: spoken, act: act)
            }
            VStack(alignment: .leading, spacing: BWSpace.s) {
                parts(name, label, spoken: spoken, act: act)
            }
        }
    }

    @ViewBuilder
    private func parts(_ name: String, _ label: String, spoken: String, act: @escaping () -> Void) -> some View {
        Text(name).bwFont(.body).foregroundStyle(.bwText).frame(maxWidth: .infinity, alignment: .leading)
        Button(label, action: act)
            .buttonStyle(BWSecondaryButtonStyle(compact: true))
            .disabled(model.isBusy)
            .accessibilityLabel(spoken)
    }
}
