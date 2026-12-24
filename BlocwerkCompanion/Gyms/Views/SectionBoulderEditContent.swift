import SwiftUI

/// What `SectionBoulderEditPage` shows once it knows where to save. Saved, it goes back to the boulder.
struct SectionBoulderEditContent: View {
    let sectionId: UUID
    @State var model: SectionBoulderEditModel

    @Environment(WallLiveCenter.self) private var live
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        BWPage {
            BWPageTitle("Edit boulder")
            if let form = Binding($model.form) {
                SectionBoulderFields(form: form, gradeIsOpen: model.gradeIsOpen)
                    .disabled(model.isBusy)
                if let error = model.error {
                    BWNotice(text: error, kind: .danger)
                }
                Button(model.isBusy ? "Saving..." : "Save") { Task { await save() } }
                    .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
                    .disabled(model.isBusy)
                Button("Cancel") { dismiss() }
                    .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
                    .disabled(model.isBusy)
            } else if model.isMissing {
                BWEmptyState(message: "Boulder not found, or not yours to change.")
            } else if let error = model.loadError {
                BWEmptyState(title: "This boulder is not available", message: error) {
                    Button("Try again") { Task { await model.load() } }
                        .buttonStyle(BWPrimaryButtonStyle(compact: true))
                }
            } else {
                BWLoadingText()
            }
        }
        .bwTopBar()
        .task { await model.load() }
        .onChange(of: model.error) { _, error in
            if let error {
                AccessibilityNotification.Announcement(error).post()
            }
        }
    }

    private func save() async {
        if await model.save() {
            live.bump(sectionId)
            dismiss()
        }
    }
}
