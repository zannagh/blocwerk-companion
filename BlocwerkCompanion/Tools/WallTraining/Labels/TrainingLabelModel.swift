import Foundation
import Observation

/// A training photo's labels as the page shows them, with the areas and the whole-image statement drawn and saved here
/// (`TrainingLabelModel+Areas`); the holds are changed in the hold editor (`TrainingHoldEditing`). A save from another
/// page meanwhile is not overwritten: the page says so and offers the newest labels.
@MainActor
@Observable
final class TrainingLabelModel {
    let projectId: UUID
    let service: any WallTrainingService
    private(set) var draft: TrainingDraft?
    /// The stamp the next save goes against.
    private(set) var stamp = 0
    /// A save of the areas is under way: nothing is edited meanwhile, so no edit is lost when it is read back.
    var isSaving = false
    /// The labels were saved meanwhile from another page: only "Load the newest labels" goes on.
    private(set) var isStale = false
    var notice: String?
    /// The live view of the hold search is showing, with the photo in it.
    var isWatched = false
    var failure: String?

    // The areas (see TrainingLabelModel+Areas).
    var areas: [TrainingLabelArea] = []
    var wholeImageChecked = false
    var areasChanged = false
    var drawKind: TrainingAreaKind = .ignore
    var drawReason: TrainingIgnoreReason = .person

    /// The notice is still to read, which the labels do not say themselves.
    private let isReadOnly: Bool

    init(projectId: UUID, service: any WallTrainingService, isReadOnly: Bool = false) {
        self.isReadOnly = isReadOnly
        self.projectId = projectId
        self.service = service
    }

    var editable: Bool {
        draft?.editable == true && !isStale && !isReadOnly
    }

    /// Edits are taken: editable, and no save under way.
    var mayEdit: Bool {
        editable && !isSaving
    }

    var holds: [TrainingLabelHold] {
        draft?.holds ?? []
    }

    /// Unsaved areas: leaving asks first.
    var hasUnsaved: Bool {
        areasChanged
    }

    /// No editor to offer (an instance without the app's labelling routes, the labels cannot be read) or the holds are
    /// still being detected: the page shows the photo and the web's editor instead.
    var showsFallback: Bool {
        guard let draft else {
            return failure != nil
        }
        return draft.isDetecting && !isWatched
    }

    /// Reads the labels; unsaved areas are dropped.
    func load() async {
        do {
            take(try await service.draft(projectId))
            failure = nil
        } catch is CancellationError {
            return
        } catch {
            failure = TrainingText.message(for: error)
        }
    }

    func detectAgain() async {
        do {
            try await service.detectAgain(projectId)
            await load()
        } catch {
            fail(error)
        }
    }

    /// A refusal; the instance's 409 for labels saved meanwhile stops editing until the newest labels are read.
    func fail(_ error: any Error) {
        let message = TrainingText.message(for: error)
        isStale = TrainingText.isSavedMeanwhile(message)
        failure = message
    }

    private func take(_ next: TrainingDraft) {
        draft = next
        stamp = next.stamp
        areas = next.areas
        wholeImageChecked = next.wholeImageChecked
        areasChanged = false
        isStale = false
    }
}
