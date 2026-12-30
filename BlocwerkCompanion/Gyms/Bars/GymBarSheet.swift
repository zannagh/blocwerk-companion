import SwiftUI

/// "Bar from this gym": asks first, then says that it is done, in the website's words.
struct GymBarSheet: View {
    @State private var model: GymBarSheetModel

    @Environment(\.dismiss) private var dismiss

    init(subject: GymBarSubject, gymId: UUID, service: any GymService) {
        _model = State(initialValue: GymBarSheetModel(subject: subject, gymId: gymId, service: service))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: BWSpace.xl) {
                Text("Bar from this gym")
                    .bwFont(.sectionTitle)
                    .foregroundStyle(.bwTextHeading)
                    .accessibilityAddTraits(.isHeader)
                if model.isDone {
                    BWNotice(text: GymBarSheetModel.done, kind: .success)
                    Button("Done") { dismiss() }
                        .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
                } else {
                    asking
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(BWSpace.xxxl)
        }
        .presentationBackground(.bwBgSurface)
        .presentationDetents([.medium, .large])
        .interactiveDismissDisabled(model.isBusy)
        .onChange(of: model.isDone) { announce(GymBarSheetModel.done) }
        .onChange(of: model.error) { announce(model.error) }
    }

    @ViewBuilder
    private var asking: some View {
        Text(model.subject.question).bwFont(.body).foregroundStyle(.bwText)
        if let error = model.error {
            BWNotice(text: error, kind: .danger)
        }
        Button("Bar") { Task { await model.bar() } }
            .buttonStyle(BWDangerButtonStyle(fullWidth: true))
            .disabled(model.isBusy)
        Button("Cancel") { dismiss() }
            .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
            .disabled(model.isBusy)
    }

    private func announce(_ words: String?) {
        if let words {
            AccessibilityNotification.Announcement(words).post()
        }
    }
}
