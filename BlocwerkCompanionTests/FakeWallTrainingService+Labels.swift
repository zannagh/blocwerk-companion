import Foundation
@testable import Blocwerk

/// The fake instance's labelling: saves against the stamp, as the instance does.
extension FakeWallTrainingService {
    static let stale = "The labels were saved meanwhile from another page. Load the newest labels first."
    static let addedIdTaken = "A new hold has the id of a hold already labelled. Give it a new id."

    func draft(_ id: UUID) async throws -> TrainingDraft {
        await state.withLock { $0.draftGate }?.wait()
        return try state.withLock { s in
            s.drafts += 1
            if let refusal = s.draftRefusal { throw refusal }
            guard !s.failsDrafts else { throw URLError(.notConnectedToInternet) }
            guard let labels = s.labels[id] else { throw APIError.status(404) }
            return labels.draft
        }
    }

    func canArrow() async -> Bool {
        state.withLock { $0.takesArrows }
    }

    func canSayRight() async -> Bool {
        state.withLock { $0.takesRight }
    }

    func sayRight(_ id: UUID, hold: UUID, stamp: Int, right: Bool) async throws -> TrainingRightSaved {
        try state.withLock { s in
            s.rightStamps.append(stamp)
            if s.rateLimitsRight > 0 {
                s.rateLimitsRight -= 1
                throw APIError.rateLimited(retryAfter: 2)
            }
            if s.dropsRight > 0 {
                s.dropsRight -= 1
                throw URLError(.timedOut)
            }
            guard var labels = s.labels[id], labels.stamp == stamp else {
                throw APIError.rejected(message: TrainingText.savedMeanwhile)
            }
            if right {
                labels.vouched.insert(hold)
            } else {
                labels.vouched.remove(hold)
            }
            labels.stamp += 1
            s.labels[id] = labels
            if s.losesRight > 0 {
                s.losesRight -= 1
                throw URLError(.timedOut)
            }
            return TrainingRightSaved(stamp: labels.stamp, unchecked: labels.draft.unchecked)
        }
    }

    func saveDraft(_ id: UUID, _ save: TrainingDraftSave) async throws -> TrainingSaved {
        if let gate {
            await gate.wait()
        }
        try state.withLock { s in
            s.sent.append(save)
            // Before the stamp, as the instance does.
            let stored = Set((s.labels[id]?.holds ?? []).map(\.id))
            guard save.added.allSatisfy({ !stored.contains($0.id) }) else { throw APIError.rejected(message: Self.addedIdTaken) }
        }
        let saved = try change(id, stamp: save.stamp) { labels in
            let updated = Dictionary(uniqueKeysWithValues: save.updated.map { ($0.id, $0) })
            labels.holds = labels.holds.filter { !save.deleted.contains($0.id) }.map { hold in
                guard var edit = updated[hold.id] else { return hold }
                edit.detected = hold.detected
                return edit
            } + save.added
        }
        try state.withLock { s in
            if s.savedElsewhereAfterSaves {
                s.labels[id]?.stamp += 1
            }
            if s.losesSaves > 0 {
                s.losesSaves -= 1
                throw URLError(.timedOut)
            }
        }
        return saved
    }

    func saveAreas(_ id: UUID, _ save: TrainingAreasSave) async throws -> TrainingSaved {
        if let gate {
            await gate.wait()
        }
        return try change(id, stamp: save.stamp) { labels in
            labels.areas = save.areas
            labels.wholeImageChecked = save.wholeImageChecked
        }
    }

    func detectAgain(_ id: UUID) async throws {
        state.withLock { $0.labels[id]?.detection = "Pending" }
    }

    func check(_ id: UUID, everyHold: Bool) async throws -> TrainingCheck {
        state.withLock { s in
            let holds = s.labels[id]?.holds.count ?? 0
            return TrainingCheck(blocks: s.checkBlocks, warnings: [], holds: holds, checkedHolds: holds, rejected: 0, canConfirm: s.checkBlocks.isEmpty)
        }
    }

    func confirm(_ id: UUID, stamp: Int) async throws -> TrainingConfirmed {
        try state.withLock { s in
            if let block = s.checkBlocks.first { throw APIError.rejected(message: block) }
            guard s.labels[id]?.stamp == stamp else { throw APIError.rejected(message: Self.stale) }
            if let index = s.projects.firstIndex(where: { $0.id == id }) {
                s.projects[index] = Self.project(id, title: s.projects[index].title, state: "Confirmed", rights: s.projects[index].rights)
            }
            return TrainingConfirmed(version: 1)
        }
    }

    private func change(_ id: UUID, stamp: Int, _ edit: (inout FakeLabels) -> Void) throws -> TrainingSaved {
        try state.withLock { s in
            guard var labels = s.labels[id] else { throw APIError.status(404) }
            guard labels.stamp == stamp else { throw APIError.rejected(message: Self.stale) }
            edit(&labels)
            s.saves += 1
            labels.stamp += 1
            s.labels[id] = labels
            return TrainingSaved(stamp: labels.stamp)
        }
    }
}
