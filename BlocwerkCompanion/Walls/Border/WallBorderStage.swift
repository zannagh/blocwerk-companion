import SwiftUI

/// The centre photo with the border on it, on the hold editor's stage.
struct WallBorderStage: View {
    let wallId: UUID
    let sha: String?
    let model: WallBorderModel
    let session: HoldEditorSession

    var body: some View {
        WallPhoto(wallId: wallId, sha: sha, widths: WallPhotoWidths.zoomed + WallPhotoWidths.card) { photo in
            HoldStage(session: session, photo: photo, state: state)
                // The stage opens filling its height; the line is around the photo, so all of it has to show.
                .task {
                    try? await Task.sleep(for: .milliseconds(150))
                    session.showWholePhoto()
                }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
    }

    /// Without the right to change it, no hold is picked: the line shows and a finger only moves the photo.
    private var state: HoldStageState {
        var state = HoldStageState()
        state.holds = session.model.holds
        state.selectedId = model.canEdit ? session.model.selectedId : nil
        state.showsPoints = model.canEdit && session.isShaping
        state.outlineTool = session.outlineTool
        state.pickedPoint = session.pickedPoint
        state.wholePhotoRequests = session.wholePhotoRequests
        state.label = model.border == nil ? "Panel photo without a border" : "Panel photo with the wall's border"
        return state
    }
}
