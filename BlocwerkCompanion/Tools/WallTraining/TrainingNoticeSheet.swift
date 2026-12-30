import SwiftUI

/// The notice before the first use, to read or to put off: nothing is agreed by closing it.
struct TrainingNoticeSheet: View {
    let model: WallTrainingListModel

    @Environment(\.dismiss) private var dismiss

    private static let failureID = "failure"

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: BWSpace.l) {
                    if let failure = model.failure {
                        BWNotice(text: failure, kind: .danger).id(Self.failureID)
                    }
                    if let notice = model.notice {
                        text(notice)
                        agree(notice.version)
                    }
                    Button("Not now") { dismiss() }
                        .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
                }
                .padding(BWSpace.xl)
            }
            // The error stands above the text, out of sight of who has just tapped below it.
            .onChange(of: model.failure) { _, failure in
                if failure != nil {
                    proxy.scrollTo(Self.failureID, anchor: .top)
                }
            }
            // A new version starts at its top.
            .id(model.notice?.version)
        }
        .background(.bwBg)
    }

    private func agree(_ shown: Int) -> some View {
        Button("I have read this") {
            Task {
                if await model.readNotice(version: shown) {
                    dismiss()
                }
            }
        }
        .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
        .disabled(model.isReadingNotice)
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
