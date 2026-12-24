import SwiftUI

/// "Change this section": its name, a reset and its undoing, closing and opening. For the people who run the gym.
struct SectionManageCard: View {
    let section: SectionBoulders
    @Bindable var model: SectionManageModel

    @Environment(WallLiveCenter.self) private var live
    @State private var isOpen = false
    @State private var asksReset = false
    @State private var asksUndo = false
    @State private var asksClose = false

    var body: some View {
        DisclosureGroup(isExpanded: $isOpen) {
            VStack(alignment: .leading, spacing: BWSpace.l) {
                if let error = model.error {
                    BWNotice(text: error, kind: .danger)
                }
                if let said = model.said {
                    BWNotice(text: said, kind: .success)
                }
                rename
                if section.isClosed {
                    Button("Open this section again") { act { await model.setClosed(false) } }
                } else {
                    if !section.boulders.isEmpty {
                        reset
                    }
                    if let last = section.lastReset {
                        undo(last)
                    }
                    close
                }
            }
            .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
            .disabled(model.isBusy)
            // The grey is for the fold's arrow alone: a question's button in it would look switched off.
            .tint(.bwAccent)
            .padding(.top, BWSpace.m)
        } label: {
            Text("Change this section")
                .bwFont(.button)
                .foregroundStyle(.bwTextHeading)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        }
        .tint(.bwTextSecondary)
        .bwCard(padding: BWSpace.xl)
        .onAppear { model.open(on: section) }
    }

    private var rename: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Text("Name").bwFont(.small).foregroundStyle(.bwTextSecondary).accessibilityHidden(true)
            BWInputField(title: "Name of the section", text: $model.name)
            Button("Rename") { act(model.rename) }
                .disabled(!model.canRename(from: section.name))
        }
    }

    private var reset: some View {
        Button("This section was reset") { asksReset = true }
            .confirmationDialog(
                SectionManageModel.resetQuestion(section.boulders.count), isPresented: $asksReset, titleVisibility: .visible
            ) {
                Button("All of them are gone", role: .destructive) { act(model.reset) }
            }
    }

    private func undo(_ last: SectionLastReset) -> some View {
        Button("Undo the last reset") { asksUndo = true }
            .confirmationDialog(
                SectionManageModel.undoQuestion(last.boulders), isPresented: $asksUndo, titleVisibility: .visible
            ) {
                Button("Bring back") { act { await model.undo(last) } }
            }
    }

    private var close: some View {
        Button("Close this section") { asksClose = true }
            .confirmationDialog(SectionManageModel.closeQuestion, isPresented: $asksClose, titleVisibility: .visible) {
                Button("Close it") { act { await model.setClosed(true) } }
            }
    }

    private func act(_ change: @escaping () async -> Bool) {
        Task {
            if await change() {
                // The section's pages read themselves again.
                live.bump(section.id)
            }
            if let words = model.error ?? model.said {
                AccessibilityNotification.Announcement(words).post()
            }
        }
    }
}
