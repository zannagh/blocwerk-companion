import SwiftUI

/// What the owner reads before the switch goes on: Wall Training's notice where it is unread, then the wall's text.
struct TrainingWallTextSheet: View {
    let model: TrainingWallModel
    let service: any TrainingWallService

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: BWSpace.l) {
                if let failure = model.failure {
                    BWNotice(text: failure, kind: .danger)
                }
                if let notice = model.state?.notice {
                    noticePart(notice)
                } else if let text = model.state?.text {
                    wallPart(text)
                }
                Button("Cancel") { dismiss() }
                    .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
            }
            .padding(BWSpace.xl)
        }
        // A new text starts at its top.
        .id("\(model.state?.notice?.version ?? 0)-\(model.state?.text.version ?? 0)")
        .background(.bwBg)
        .disabled(model.isBusy)
    }

    @ViewBuilder
    private func noticePart(_ notice: TrainingNotice) -> some View {
        title(notice.title)
        ForEach(notice.sections, id: \.self) { section in
            Text(section.heading).bwFont(.itemName).foregroundStyle(.bwTextHeading).accessibilityAddTraits(.isHeader)
            Text(section.text).bwFont(.secondary).foregroundStyle(.bwText)
        }
        Button("I have read this") { Task { await model.readNotice(service) } }
            .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
    }

    @ViewBuilder
    private func wallPart(_ text: TrainingWallText) -> some View {
        title("Offer this wall's photos?")
        ForEach(text.paragraphs, id: \.self) {
            Text($0).bwFont(.secondary).foregroundStyle(.bwText)
        }
        if model.state?.canAgreeHere == true {
            Button("I agree, switch on") {
                Task {
                    if await model.switchOn(service, textVersion: text.version) {
                        dismiss()
                    }
                }
            }
            .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
        } else {
            TrainingWallWebLink(wallId: model.wallId)
        }
    }

    private func title(_ text: String) -> some View {
        Text(text).bwFont(.pageTitle).foregroundStyle(.bwTextHeading).accessibilityAddTraits(.isHeader)
    }
}
