import SwiftUI

/// Editing a boulder of a section, marking it as gone and bringing it back: each only where the instance allows it.
struct SectionBoulderActions: View {
    let boulder: SectionBoulderDetail
    let model: SectionBoulderActionsModel

    @Environment(WallLiveCenter.self) private var live
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var asksArchive = false
    @State private var asksAll = false

    var body: some View {
        if let error = model.error {
            BWNotice(text: error, kind: .danger)
        }
        if let said = model.said {
            BWNotice(text: said, kind: .success)
        }
        if boulder.mayEdit == true || boulder.mayArchive == true || boulder.mayBringBack == true {
            layout {
                if boulder.mayEdit == true {
                    NavigationLink("Edit", value: WallRoute.editSectionBoulder(
                        gymId: boulder.gymId, sectionId: boulder.sectionId, boulderId: boulder.id))
                }
                if boulder.mayArchive == true {
                    archive
                }
                if boulder.mayBringBack == true {
                    Button("Bring it back") { act(model.bringBack) }
                }
                if let gone = boulder.goneBySamePerson, gone > 1 {
                    bringBackAll(gone)
                }
            }
            .buttonStyle(BWSecondaryButtonStyle(compact: true))
            .disabled(model.isBusy)
        }
    }

    /// With large text one stands under the other, where a long one can wrap.
    private var layout: AnyLayout {
        textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: BWSpace.m)) : AnyLayout(FlowRow(spacing: BWSpace.m))
    }

    private var archive: some View {
        Button("It's gone from the wall") { asksArchive = true }
            .confirmationDialog(
                SectionBoulderActionsModel.archiveQuestion(isTeam: boulder.mayGrade == true), isPresented: $asksArchive,
                titleVisibility: .visible
            ) {
                Button("It's gone") { act(model.archive) }
            }
    }

    private func bringBackAll(_ gone: Int) -> some View {
        Button("Bring back \(gone) this climber marked as gone") { asksAll = true }
            .confirmationDialog(
                SectionBoulderActionsModel.bringBackAllQuestion(gone), isPresented: $asksAll, titleVisibility: .visible
            ) {
                Button("Bring them back") { act(model.bringBackAll) }
            }
    }

    private func act(_ change: @escaping () async -> Bool) {
        Task {
            if await change() {
                // The boulder's page and the lists behind it read themselves again.
                live.bump(boulder.sectionId)
            }
            if let words = model.error ?? model.said {
                AccessibilityNotification.Announcement(words).post()
            }
        }
    }
}
