import Foundation
import Observation

/// The training photo open in the hold editor. Newer labels always come with a new holder and a new editor, so that no
/// change made on older ones can be saved against their stamp.
@MainActor
@Observable
final class TrainingHoldEditing {
    let projectId: UUID
    private(set) var session: HoldEditorSession?
    private(set) var holder: TrainingLabelHolder?
    private(set) var failure: String?

    @ObservationIgnored private let service: any WallTrainingService
    @ObservationIgnored private let store: UserDefaults

    init(projectId: UUID, service: any WallTrainingService, store: UserDefaults = HoldLayers.store) {
        self.projectId = projectId
        self.service = service
        self.store = store
    }

    func open() async {
        if session == nil {
            await read { true }
        }
    }

    /// "Load the newest labels": unsaved changes are dropped once they are read.
    func loadNewest() async {
        await read { true }
    }

    /// After a discard that could not know what the instance has: the newest labels, unless an edit was begun meanwhile.
    func readAfterDiscard() async {
        guard let session, session.model.needsReading else {
            return
        }
        let model = session.model
        await read { self.session === session && !model.hasChanges && !model.history.isOpen && !model.isSaving }
        if failure != nil {
            model.failure = HoldEditorText.mayHaveArrived
        }
    }

    private func read(isWanted: () -> Bool) async {
        do {
            let draft = try await service.draft(projectId)
            let next = TrainingLabelHolder(projectId: projectId, service: service, draft: draft)
            let model = HoldEditorModel(panelId: projectId, source: next.source, offers: .labels)
            await model.load()
            failure = nil
            guard isWanted() else {
                return
            }
            holder = next
            let opened = HoldEditorSession(model: model, tools: nil, after: session, store: store)
            opened.labels = next
            session = opened
        } catch is CancellationError {
            return
        } catch {
            failure = TrainingText.message(for: error)
        }
    }
}
