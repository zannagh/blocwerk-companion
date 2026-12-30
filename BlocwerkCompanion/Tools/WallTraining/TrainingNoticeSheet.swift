import SwiftUI

/// The notice before the first use, to read or to put off: nothing is agreed by closing it.
struct TrainingNoticeSheet: View {
    let model: WallTrainingListModel

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: BWSpace.l) {
                if let notice = model.notice {
                    text(notice)
                }
                if let failure = model.failure {
                    BWNotice(text: failure, kind: .danger)
                }
                Button("I have read this") {
                    Task {
                        if await model.readNotice() {
                            dismiss()
                        }
                    }
                }
                .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
                .disabled(model.isReadingNotice || model.notice == nil)
                Button("Not now") { dismiss() }
                    .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
            }
            .padding(BWSpace.xl)
        }
        .background(.bwBg)
    }

    @ViewBuilder
    private func text(_ notice: TrainingNotice) -> some View {
        Text(notice.title)
            .bwFont(.pageTitle)
            .foregroundStyle(.bwTextHeading)
            .accessibilityAddTraits(.isHeader)
        ForEach(notice.sections, id: \.self) { section in
            VStack(alignment: .leading, spacing: BWSpace.s) {
                Text(section.heading)
                    .bwFont(.itemName)
                    .foregroundStyle(.bwTextHeading)
                    .accessibilityAddTraits(.isHeader)
                Text(section.text)
                    .bwFont(.secondary)
                    .foregroundStyle(.bwText)
            }
        }
    }
}
