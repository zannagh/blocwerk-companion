import SwiftUI

/// One question of the Finish sheet with its two answers; nothing is chosen until the reader does.
struct TrainingChoice: View {
    let question: String
    let yes: String
    let no: String
    @Binding var value: Bool?

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            Text(question)
                .bwFont(.itemName)
                .foregroundStyle(.bwTextHeading)
                .accessibilityAddTraits(.isHeader)
            answer(yes, true)
            answer(no, false)
        }
    }

    private func answer(_ title: String, _ meaning: Bool) -> some View {
        Button { value = meaning } label: {
            Label(title, systemImage: value == meaning ? "largecircle.fill.circle" : "circle")
        }
        .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
        .accessibilityAddTraits(value == meaning ? .isSelected : [])
    }
}
