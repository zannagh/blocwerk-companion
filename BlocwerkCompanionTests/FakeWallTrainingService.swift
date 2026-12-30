import Foundation
import Synchronization
@testable import Blocwerk

/// Wall Training in memory: one project per upload, refusals as the instance words them.
final class FakeWallTrainingService: WallTrainingService {
    struct State {
        var enabled = true
        var notice: TrainingNotice?
        /// The versions sent as read.
        var read: [Int] = []
        /// The notice read does not arrive, or it is stored and its answer lost.
        var failsRead = false
        var losesReadAnswer = false
        var projects: [TrainingProject] = []
        var versions: [UUID: [TrainingVersion]] = [:]
        var uploads = 0
        var refusal: String?
        /// The labels of each project, as the instance keeps them.
        var labels: [UUID: FakeLabels] = [:]
        var drafts = 0
        /// Whether the instance takes arrows.
        var takesArrows = false
        /// Whether the instance takes "Right".
        var takesRight = false
        /// The next presses are one too many.
        var rateLimitsRight = 0
        /// Every "Right" sent, also the refused ones: its stamp.
        var rightStamps: [Int] = []
        /// The next "Right"s do not arrive, or arrive and their answer is lost.
        var dropsRight = 0
        var losesRight = 0
        var checkBlocks: [String] = []
        var saves = 0
        /// Every draft save sent, also the refused ones.
        var sent: [TrainingDraftSave] = []
        /// The next saves arrive, and the answer is lost.
        var losesSaves = 0
        var failsDrafts = false
        /// Reading the labels is refused with it.
        var draftRefusal: APIError?
        /// Somebody else saves right after each of ours.
        var savedElsewhereAfterSaves = false
        /// Nil: an instance without merge and split.
        var holdRoutes: TrainingHoldRoutes?
        /// Holds each read of the labels until released.
        var draftGate: AsyncGate?
    }

    let state = Mutex(State())
    /// Holds each save of labels or areas until released, when set.
    let gate: AsyncGate?

    init(gate: AsyncGate? = nil) {
        self.gate = gate
    }

    static func project(_ id: UUID, title: String = "Spraywall", state: String = "Draft", rights: TrainingRights = .empty) -> TrainingProject {
        TrainingProject(
            id: id, title: title, state: state, detection: "Done", imageWidth: 4032, imageHeight: 3024, createdAt: .now,
            blurry: false, similar: [], rights: rights, rightsMissing: rights.accepted ? nil : "Tick the statement.",
            statement: "I may share this photo.", openLicences: ["CC0", "CC BY", "CC BY-SA"])
    }

    func holdRoutes(_ projectId: UUID) async -> TrainingHoldRoutes? {
        state.withLock { $0.holdRoutes }
    }

    func overview() async throws -> TrainingOverview {
        state.withLock { s in
            TrainingOverview(
                visible: s.enabled || !s.projects.isEmpty, enabled: s.enabled,
                usage: TrainingUsage(projects: s.projects.count, maxProjects: 100, bytes: 0, maxBytes: 2_147_483_648),
                projects: s.projects.map {
                    TrainingItem(id: $0.id, title: $0.title, state: $0.state, detection: $0.detection, createdAt: $0.createdAt, storedBytes: 0)
                },
                notice: s.notice)
        }
    }

    func readNotice(version: Int) async throws {
        try state.withLock { s in
            if s.failsRead {
                throw URLError(.notConnectedToInternet)
            }
            s.read.append(version)
            guard version == s.notice?.version else {
                throw APIError.rejected(message: "The notice has changed.")
            }
            s.notice = nil
            if s.losesReadAnswer {
                throw URLError(.networkConnectionLost)
            }
        }
    }

    func upload(_ jpeg: Data) async throws -> UUID {
        try state.withLock { s in
            guard s.enabled else {
                throw APIError.rejected(message: "Wall Training is not switched on for this account.")
            }
            guard s.notice == nil else {
                throw APIError.rejected(message: "Read the notice on the website first.")
            }
            s.uploads += 1
            let id = UUID()
            s.projects.insert(Self.project(id), at: 0)
            return id
        }
    }

    func project(_ id: UUID) async throws -> TrainingProject {
        try find(id)
    }

    func rename(_ id: UUID, title: String) async throws -> TrainingProject {
        try update(id) { Self.project($0.id, title: title, state: $0.state, rights: $0.rights) }
    }

    func saveRights(_ id: UUID, _ rights: TrainingRights) async throws -> TrainingProject {
        try update(id) { Self.project($0.id, title: $0.title, state: $0.state, rights: rights) }
    }

    func delete(_ id: UUID) async throws {
        state.withLock { $0.projects.removeAll { $0.id == id } }
    }

    func preview(_ id: UUID) async throws -> Data {
        Data()
    }

    func versions(_ id: UUID) async throws -> [TrainingVersion] {
        state.withLock { $0.versions[id] ?? [] }
    }

    func editAgain(_ id: UUID) async throws -> TrainingProject {
        try update(id) { project in
            guard project.state == "Confirmed" else {
                throw APIError.rejected(message: "This project can no longer be changed.")
            }
            return Self.project(project.id, title: project.title, state: "Draft", rights: project.rights)
        }
    }

    func withdraw(_ id: UUID) async throws -> TrainingProject {
        try update(id) { Self.project($0.id, title: $0.title, state: "Withdrawn", rights: $0.rights) }
    }

    private func find(_ id: UUID) throws -> TrainingProject {
        guard let project = state.withLock({ $0.projects.first { $0.id == id } }) else {
            throw APIError.status(404)
        }
        return project
    }

    private func update(_ id: UUID, _ change: (TrainingProject) throws -> TrainingProject) throws -> TrainingProject {
        try state.withLock { s in
            if let refusal = s.refusal {
                throw APIError.rejected(message: refusal)
            }
            guard let index = s.projects.firstIndex(where: { $0.id == id }) else {
                throw APIError.status(404)
            }
            s.projects[index] = try change(s.projects[index])
            return s.projects[index]
        }
    }
}
