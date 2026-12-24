import UIKit

/// One sample project with two holds for screenshots and UI tests (`-bwTrainingSample YES`); changes are not kept.
struct FixtureWallTrainingService: WallTrainingService {
    private static let id = UUID(uuidString: "0c1f3a52-6f0e-4b0a-9a51-3f3c7a4d2e10")!

    private var sample: TrainingProject {
        TrainingProject(
            id: Self.id, title: "Sample wall", state: "Draft", detection: "Done", imageWidth: 900, imageHeight: 1200, createdAt: .now,
            blurry: false, similar: [], rights: .empty, rightsMissing: nil, statement: "I may share this photo.", openLicences: ["CC0"])
    }

    private var holds: [TrainingLabelHold] {
        [(0.3, 0.3), (0.7, 0.6)].map { x, y in
            var hold = TrainingLabelHold.added(x: x, y: y)
            hold.radius = 0.08
            return hold
        }
    }

    func overview() async throws -> TrainingOverview {
        TrainingOverview(
            visible: true, enabled: true, usage: nil,
            projects: [TrainingItem(
                id: Self.id, title: sample.title, state: sample.state, detection: sample.detection, createdAt: .now, storedBytes: 0)])
    }

    func preview(_ id: UUID) async throws -> Data {
        await MainActor.run {
            UIGraphicsImageRenderer(size: CGSize(width: 900, height: 1200)).jpegData(withCompressionQuality: 0.8) { context in
                UIColor.brown.setFill()
                context.fill(CGRect(x: 0, y: 0, width: 900, height: 1200))
            }
        }
    }

    func draft(_ id: UUID) async throws -> TrainingDraft {
        TrainingDraft(
            stamp: 1, detection: "Done", detectionError: nil, editable: true, canRetry: false, unchecked: [], wholeImageChecked: false,
            holds: holds, areas: [])
    }

    func project(_ id: UUID) async throws -> TrainingProject { sample }
    func versions(_ id: UUID) async throws -> [TrainingVersion] { [] }
    func upload(_ jpeg: Data) async throws -> UUID { throw APIError.status(404) }
    func rename(_ id: UUID, title: String) async throws -> TrainingProject { sample }
    func saveRights(_ id: UUID, _ rights: TrainingRights) async throws -> TrainingProject { sample }
    func delete(_ id: UUID) async throws {}
    func editAgain(_ id: UUID) async throws -> TrainingProject { sample }
    func withdraw(_ id: UUID) async throws -> TrainingProject { sample }
    func saveDraft(_ id: UUID, _ save: TrainingDraftSave) async throws -> TrainingSaved { TrainingSaved(stamp: save.stamp + 1) }
    func saveAreas(_ id: UUID, _ save: TrainingAreasSave) async throws -> TrainingSaved { TrainingSaved(stamp: save.stamp + 1) }
    func detectAgain(_ id: UUID) async throws {}
    func check(_ id: UUID) async throws -> TrainingCheck {
        TrainingCheck(blocks: [], warnings: [], holds: 2, checkedHolds: 2, rejected: 0, canConfirm: false)
    }

    func confirm(_ id: UUID, stamp: Int) async throws -> TrainingConfirmed { throw APIError.status(404) }
}
