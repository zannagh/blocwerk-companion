import Foundation
@testable import Blocwerk

/// An instance without the app's Wall Training routes: every call is a bare 404.
struct RefusingTrainingService: WallTrainingService {
    func overview() async throws -> TrainingOverview { throw APIError.status(404) }
    func readNotice(version: Int) async throws { throw APIError.status(404) }
    func upload(_ jpeg: Data) async throws -> UUID { throw APIError.status(404) }
    func project(_ id: UUID) async throws -> TrainingProject { throw APIError.status(404) }
    func rename(_ id: UUID, title: String) async throws -> TrainingProject { throw APIError.status(404) }
    func saveRights(_ id: UUID, _ rights: TrainingRights) async throws -> TrainingProject { throw APIError.status(404) }
    func delete(_ id: UUID) async throws { throw APIError.status(404) }
    func preview(_ id: UUID) async throws -> Data { throw APIError.status(404) }
    func versions(_ id: UUID) async throws -> [TrainingVersion] { throw APIError.status(404) }
    func editAgain(_ id: UUID) async throws -> TrainingProject { throw APIError.status(404) }
    func withdraw(_ id: UUID) async throws -> TrainingProject { throw APIError.status(404) }
    func draft(_ id: UUID) async throws -> TrainingDraft { throw APIError.status(404) }
    func saveDraft(_ id: UUID, _ save: TrainingDraftSave) async throws -> TrainingSaved { throw APIError.status(404) }
    func saveAreas(_ id: UUID, _ save: TrainingAreasSave) async throws -> TrainingSaved { throw APIError.status(404) }
    func detectAgain(_ id: UUID) async throws { throw APIError.status(404) }
    func check(_ id: UUID, everyHold: Bool) async throws -> TrainingCheck { throw APIError.status(404) }
    func confirm(_ id: UUID, stamp: Int) async throws -> TrainingConfirmed { throw APIError.status(404) }
}
