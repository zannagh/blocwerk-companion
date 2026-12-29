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
    /// False when the instance refused, so that asking again would not help.
    @discardableResult
    func readAfterDiscard() async -> Bool {
        guard let session, session.model.canReadAgain else {
            return true
        }
        let model = session.model
        guard let error = await read(isWanted: { self.session === session && model.canReadAgain }) else {
            return true
        }
        if case APIError.rateLimited = error {
            return true
        }
        let isRefused = APIError.isRefusal(error)
        model.failure = isRefused ? TrainingText.message(for: error) : HoldEditorText.mayHaveArrived
        return !isRefused
    }

    /// Answers with why it failed.
    @discardableResult
    private func read(isWanted: () -> Bool) async -> (any Error)? {
        do {
            let draft = try await service.draft(projectId)
            let next = TrainingLabelHolder(projectId: projectId, service: service, draft: draft)
            let routes = await service.holdRoutes(projectId)
            let offers: HoldEditorOffers = routes == nil ? .labels : .cuttableLabels
            let model = HoldEditorModel(panelId: projectId, source: next.source, offers: offers)
            await model.load()
            failure = nil
            guard isWanted() else {
                return nil
            }
            holder = next
            let tools = routes.map { HoldToolsModel(source: next.toolSource($0)) }
            let opened = HoldEditorSession(model: model, tools: tools, after: session, store: store)
            opened.labels = next
            session = opened
            return nil
        } catch is CancellationError {
            return nil
        } catch {
            failure = TrainingText.message(for: error)
            return error
        }
    }
}
