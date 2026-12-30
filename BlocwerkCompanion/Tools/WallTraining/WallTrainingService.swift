import Foundation

/// What the Wall Training pages read and change (`/api/v1/me/wall-training`). A refusal throws `APIError.rejected` with
/// the instance's sentence; `TrainingText.message(for:)` words the rest.
protocol WallTrainingService: Sendable {
    func overview() async throws -> TrainingOverview
    /// The person read the notice in this version; refused for another one than the instance's.
    func readNotice(version: Int) async throws
    /// Uploads a photo (JPEG) as a new project; answers its id.
    func upload(_ jpeg: Data) async throws -> UUID
    func project(_ id: UUID) async throws -> TrainingProject
    func rename(_ id: UUID, title: String) async throws -> TrainingProject
    func saveRights(_ id: UUID, _ rights: TrainingRights) async throws -> TrainingProject
    func delete(_ id: UUID) async throws
    /// The preview JPEG, people already grey.
    func preview(_ id: UUID) async throws -> Data
    func versions(_ id: UUID) async throws -> [TrainingVersion]
    func editAgain(_ id: UUID) async throws -> TrainingProject
    func withdraw(_ id: UUID) async throws -> TrainingProject

    /// The labels as the editor opens them.
    func draft(_ id: UUID) async throws -> TrainingDraft
    /// One editor save; a save from another page meanwhile throws the instance's 409 sentence.
    func saveDraft(_ id: UUID, _ save: TrainingDraftSave) async throws -> TrainingSaved
    func saveAreas(_ id: UUID, _ save: TrainingAreasSave) async throws -> TrainingSaved
    func detectAgain(_ id: UUID) async throws
    func recognition(_ id: UUID, attempt: UUID?, since: Int?) async throws -> RecognitionAnswer?
    /// What Confirm would say if `everyHold` were saved as given.
    func check(_ id: UUID, everyHold: Bool) async throws -> TrainingCheck
    func confirm(_ id: UUID, stamp: Int) async throws -> TrainingConfirmed
    /// Merge and split on the labels; nil where the instance cannot do them.
    func holdRoutes(_ projectId: UUID) async -> TrainingHoldRoutes?
    /// Whether the instance takes pull directions and squeeze axes on labels.
    func canArrow() async -> Bool
    /// Whether the instance takes "Right"; an older one is offered nothing.
    func canSayRight() async -> Bool
    /// The hold needs no change and counts as checked; `right: false` takes that back.
    func sayRight(_ id: UUID, hold: UUID, stamp: Int, right: Bool) async throws -> TrainingRightSaved
}

extension WallTrainingService {
    func holdRoutes(_ projectId: UUID) async -> TrainingHoldRoutes? {
        nil
    }

    func canArrow() async -> Bool {
        false
    }

    func canSayRight() async -> Bool {
        false
    }

    func sayRight(_ id: UUID, hold: UUID, stamp: Int, right: Bool) async throws -> TrainingRightSaved {
        throw APIError.status(404)
    }
}

extension WallTrainingService {
    /// What changed of a running hold search; nil where there is nothing to watch.
    func recognition(_ id: UUID, attempt: UUID?, since: Int?) async throws -> RecognitionAnswer? {
        nil
    }
}
