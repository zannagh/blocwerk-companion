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
    /// Asking the instance whether it can cut and join; the editor is open meanwhile.
    @ObservationIgnored private(set) var toolsAnswer: Task<Void, Never>?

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
    /// The editor is locked until they are there, so that nothing is changed that they would replace. A second call
    /// meanwhile does nothing.
    func loadNewest() async {
        guard let session, !session.isToolBusy, !session.model.isSaving else {
            return
        }
        session.isReadingChange = true
        defer { session.isReadingChange = false }
        await read { self.session === session }
    }

    /// After a discard that could not know what the instance has: the newest labels, unless an edit was begun meanwhile.
    /// False when the instance refused, so that asking again would not help.
    @discardableResult
    func readAfterDiscard() async -> Bool {
        guard let session, session.model.canReadAgain, !session.isToolBusy else {
            return true
        }
        let model = session.model
        guard let error = await read(isWanted: { self.session === session && model.canReadAgain && !session.isToolBusy }) else {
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
            let model = HoldEditorModel(panelId: projectId, source: next.source, offers: .labels)
            model.hasLabelArrows = await service.canArrow()
            await model.load()
            failure = nil
            guard isWanted() else {
                return nil
            }
            holder = next
            let opened = HoldEditorSession(model: model, tools: nil, after: session, store: store)
            opened.labels = next
            session = opened
            toolsAnswer = Task { [service, projectId] in
                opened.offersRight = await service.canSayRight()
                if let routes = await service.holdRoutes(projectId) {
                    opened.offerTools(HoldToolsModel(source: next.toolSource(routes)))
                }
            }
            return nil
        } catch is CancellationError {
            return nil
        } catch {
            failure = TrainingText.message(for: error)
            return error
        }
    }
}
