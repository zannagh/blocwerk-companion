import SwiftUI

/// The last step of a training photo: three questions, the statement, and sending.
struct TrainingFinishSheet: View {
    @Bindable var model: TrainingFinishModel
    /// Sent, with what the instance said.
    let sent: (String) -> Void
    /// A person is still visible: the page shows where to mark them.
    let markPeople: () -> Void
    let loadNewest: () -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: BWSpace.xl) {
                Text("Finish").bwFont(.pageTitle).foregroundStyle(.bwTextHeading).accessibilityAddTraits(.isHeader)
                everyHold
                personQuestion
                whoTookIt
                if model.everyHold == false {
                    ForEach(model.warnings, id: \.self) { BWNotice(text: $0, kind: .warning) }
                }
                end
            }
            .padding(BWSpace.xl)
        }
        .background(.bwBg)
        .disabled(model.isSending)
        .interactiveDismissDisabled(model.isSending)
        .task { await model.open() }
    }

    private var everyHold: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            TrainingChoice(
                question: "Does every hold in the photo have an outline?", yes: "Yes, all of them", no: "No, or not sure",
                value: $model.everyHold)
            if let every = model.everyHold {
                means(!every ? "Only what you checked is used. The rest of the photo is painted grey."
                    : model.holdCount == 0 ? "No hold has an outline, so the whole photo counts as empty."
                    : "All \(model.holdCount) holds count, and a spot without an outline counts as empty.")
            }
        }
    }

    private var personQuestion: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            TrainingChoice(question: "Is a person in the photo?", yes: "Yes", no: "No", value: $model.person)
            if model.person == true && model.people > 0 {
                means(model.people == 1 ? "One marked part is painted grey. Nobody may be left visible."
                    : "\(model.people) marked parts are painted grey. Nobody may be left visible.")
            } else if model.person == true {
                means("Mark every person first. They are painted grey before an administrator sees the photo.")
                Button("Mark people") {
                    dismiss()
                    markPeople()
                }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
            }
        }
    }

    private var whoTookIt: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            TrainingChoice(question: "Who took the photo?", yes: "I did", no: "Somebody else", value: $model.ownPhoto)
            if model.ownPhoto == false {
                TrainingSourceFields(rights: $model.rights, openLicences: model.openLicences)
            }
        }
    }

    private var end: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Text("By sending you say:").bwFont(.itemName).foregroundStyle(.bwTextHeading)
            Text(model.statement).bwFont(.secondary).foregroundStyle(.bwText)
            if let missing = model.missing {
                means(missing)
            }
            if let failure = model.failure {
                BWNotice(text: failure, kind: .danger)
            }
            if model.isStale {
                Button("Load the newest labels") {
                    dismiss()
                    loadNewest()
                }
                .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
            }
            Button(model.isSending ? "Sending…" : "Send for training") {
                Task {
                    if let answer = await model.send() {
                        dismiss()
                        sent(answer)
                    }
                }
            }
            .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
            .disabled(model.isStale || model.missing != nil)
            Button("Not yet") { dismiss() }
                .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
        }
    }

    private func means(_ text: String) -> some View {
        Text(text).bwFont(.small).foregroundStyle(.bwTextSecondary)
    }
}
