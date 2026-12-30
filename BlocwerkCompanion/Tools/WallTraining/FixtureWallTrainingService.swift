import UIKit

/// One sample project for screenshots and UI tests (`-bwTrainingSample YES`); saved labels are kept for the run.
struct FixtureWallTrainingService: WallTrainingService {
    private static let id = UUID(uuidString: "0c1f3a52-6f0e-4b0a-9a51-3f3c7a4d2e10")!

    private var sample: TrainingProject {
        TrainingProject(
            id: Self.id, title: "Sample wall", state: "Draft", detection: "Done", imageWidth: 900, imageHeight: 1200, createdAt: .now,
            blurry: false, similar: [], rights: .empty, rightsMissing: nil, statement: "I may share this photo.", openLicences: ["CC0"])
    }

    func overview() async throws -> TrainingOverview {
        TrainingOverview(
            visible: true, enabled: true, usage: nil,
            projects: [TrainingItem(
                id: Self.id, title: sample.title, state: sample.state, detection: sample.detection, createdAt: .now, storedBytes: 0)],
            notice: DebugLaunch.trainingNotice && !FixtureTrainingLabels.shared.hasReadNotice ? Self.notice : nil)
    }

    /// A sample of what an instance sends; the app has no words of its own for it.
    private static let notice = TrainingNotice(version: 1, title: "Before you add photos", sections: [
        TrainingNoticeSection(heading: "What the photos are for", text: "They train the detector that finds the holds on a wall."),
        TrainingNoticeSection(heading: "Who sees them", text: "You, and the administrators who check what is used."),
        TrainingNoticeSection(heading: "Taking them back", text: "You can withdraw or delete a photo at any time."),
    ])

    func readNotice(version: Int) async throws {
        FixtureTrainingLabels.shared.readNotice()
    }

    func preview(_ id: UUID) async throws -> Data {
        await MainActor.run {
            if let sample = RecognitionSources.samplePhoto?.jpegData(compressionQuality: 0.9) {
                return sample
            }
            return UIGraphicsImageRenderer(size: CGSize(width: 900, height: 1200)).jpegData(withCompressionQuality: 0.8) { context in
                Self.paintWall(context)
            }
        }
    }

    /// Panels and bolt holes, so that zooming and the loupe show something.
    @MainActor
    private static func paintWall(_ context: UIGraphicsImageRendererContext) {
        for row in 0..<4 {
            for column in 0..<3 {
                let tone = 0.35 + 0.12 * Double((row + column) % 3)
                UIColor(red: tone + 0.15, green: tone, blue: tone * 0.7, alpha: 1).setFill()
                context.fill(CGRect(x: column * 300, y: row * 300, width: 300, height: 300))
            }
        }
        UIColor.darkGray.setFill()
        for x in stride(from: 50, to: 900, by: 100) {
            for y in stride(from: 50, to: 1200, by: 100) {
                context.cgContext.fillEllipse(in: CGRect(x: x, y: y, width: 10, height: 10))
            }
        }
    }

    func draft(_ id: UUID) async throws -> TrainingDraft {
        FixtureTrainingLabels.shared.draft
    }

    #if DEBUG
    func recognition(_ id: UUID, attempt: UUID?, since: Int?) async throws -> RecognitionAnswer? {
        try DebugLaunch.recognition?.answer(attempt: attempt, since: since, isDirecting: false)
    }
    #endif

    func project(_ id: UUID) async throws -> TrainingProject { sample }
    func versions(_ id: UUID) async throws -> [TrainingVersion] { [] }
    func upload(_ jpeg: Data) async throws -> UUID { throw APIError.status(404) }
    func rename(_ id: UUID, title: String) async throws -> TrainingProject { sample }
    func saveRights(_ id: UUID, _ rights: TrainingRights) async throws -> TrainingProject { sample }
    func delete(_ id: UUID) async throws {}
    func editAgain(_ id: UUID) async throws -> TrainingProject { sample }
    func withdraw(_ id: UUID) async throws -> TrainingProject { sample }
    func saveDraft(_ id: UUID, _ save: TrainingDraftSave) async throws -> TrainingSaved { try FixtureTrainingLabels.shared.save(save) }
    func saveAreas(_ id: UUID, _ save: TrainingAreasSave) async throws -> TrainingSaved { try FixtureTrainingLabels.shared.save(save) }
    func detectAgain(_ id: UUID) async throws {}
    func check(_ id: UUID, everyHold: Bool) async throws -> TrainingCheck {
        TrainingCheck(blocks: [], warnings: [], holds: 4, checkedHolds: 2, rejected: 0, canConfirm: false)
    }

    func confirm(_ id: UUID, stamp: Int) async throws -> TrainingConfirmed { throw APIError.status(404) }
}
