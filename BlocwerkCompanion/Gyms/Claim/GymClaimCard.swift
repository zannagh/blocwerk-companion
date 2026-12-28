import SwiftUI

/// On a gym's page for somebody who does not maintain it: the button to ask for it, the form, and the reader's own claim
/// with its answer. The words are the website's.
struct GymClaimCard: View {
    let gymName: String
    @State private var model: GymClaimModel

    init(gymId: UUID, gymName: String, service: any GymClaiming) {
        self.gymName = gymName
        _model = State(initialValue: GymClaimModel(gymId: gymId, service: service))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            if !model.isUnsupported {
                content
            }
        }
        .task { await model.load() }
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            if let waiting = model.waiting {
                Text(waiting.status.words).bwFont(.button).foregroundStyle(.bwTextHeading)
                Text("Your claim of \(waiting.createdAt.formatted(.relative(presentation: .named)))")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
                Button("Take it back") { Task { await model.withdraw() } }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
                    .disabled(model.isBusy)
            } else if model.isOpen {
                form
            } else {
                offer
            }
            if !model.isOpen, let error = model.error {
                BWNotice(text: error, kind: .danger)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .bwCard(padding: BWSpace.xl)
    }

    private var offer: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Text("Do you run this gym?").bwFont(.button).foregroundStyle(.bwTextHeading)
            Text("Ask to take over its maintenance: map, sections and roles.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
            if let answered = model.answered {
                Text("Your last claim: \(answered.status.words)" + (answered.answer.map { ". \($0)" } ?? ""))
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
            }
            Button("Claim this gym") { model.isOpen = true }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
        }
    }

    private var form: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Text("Claim \(gymName)").bwFont(.sectionTitle).foregroundStyle(.bwTextHeading)
            Text("An app admin reads this and decides. You will get a message with the answer.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
            Picker("How are you connected to the gym?", selection: $model.relation) {
                ForEach(GymRelation.allCases, id: \.self) { Text($0.words).tag($0) }
            }
            .pickerStyle(.menu)
            Text("Why should you maintain it?").bwFont(.small).foregroundStyle(.bwTextSecondary).accessibilityHidden(true)
            TextField("", text: $model.reason, axis: .vertical)
                .lineLimit(4...8)
                .padding(BWSpace.m)
                .background(.bwInputBg, in: .rect(cornerRadius: BWRadius.md))
                .overlay { RoundedRectangle(cornerRadius: BWRadius.md).strokeBorder(.bwBorder) }
                .accessibilityLabel("Why should you maintain it?")
                .onChange(of: model.reason) {
                    if model.reason.count > GymClaimModel.reasonMost {
                        model.reason = String(model.reason.prefix(GymClaimModel.reasonMost))
                    }
                }
            Text("\(model.reason.count) / \(GymClaimModel.reasonMost)")
                .bwFont(.caption)
                .foregroundStyle(.bwTextSecondary)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .accessibilityHidden(true)
            if let error = model.error {
                BWNotice(text: error, kind: .danger)
            }
            HStack(spacing: BWSpace.m) {
                Button("Send request") { Task { await model.send() } }
                    .buttonStyle(BWPrimaryButtonStyle(compact: true))
                    .disabled(!model.canSend)
                Button("Cancel", action: model.cancel)
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
                    .disabled(model.isBusy)
            }
        }
    }
}
