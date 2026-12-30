import Foundation
import Observation

/// The training photo's labels as last read, and the stamp to save against, behind the hold editor's `PanelHoldSource`.
/// The stamp comes only from the read the holder is made with and from the answers to its own saves: newer labels are
/// read into a new holder, so that nobody's save is overwritten unseen.
@MainActor
@Observable
final class TrainingLabelHolder {
    private(set) var stamp: Int
    private(set) var holds: [TrainingLabelHold]
    /// The holds nobody vouched for yet, in reading order.
    private(set) var unchecked: [UUID]
    /// The labels were saved from another page: nothing is saved from here any more.
    private(set) var isStale = false
    /// The holds said to be right from here: each can be taken back.
    private(set) var saidRight: Set<UUID> = []

    @ObservationIgnored private let projectId: UUID
    @ObservationIgnored private let service: any WallTrainingService
    /// The points our saves drew smooth outlines through: the labels do not carry them.
    @ObservationIgnored private var curves: [UUID: [DocumentPoint]] = [:]

    init(projectId: UUID, service: any WallTrainingService, draft: TrainingDraft) {
        self.projectId = projectId
        self.service = service
        stamp = draft.stamp
        holds = draft.holds
        unchecked = draft.unchecked
    }

    /// `load` answers with the labels held and never asks the instance: the editor calls it by itself after a refused save.
    var source: PanelHoldSource {
        PanelHoldSource(
            load: { _ in await self.panelHolds },
            save: { _, batch in try await self.save(batch) })
    }

    var panelHolds: [PanelHold] {
        holds.map { $0.panelHold(control: curves[$0.id]) }
    }

    /// What the detector made of a hold it found.
    func detection(of id: UUID) -> String? {
        holds.first { $0.id == id && $0.detected }.map { $0.volumeHint ? "Detected as a volume" : "Detected" }
    }

    /// Says that a hold is right, or takes that back; its refusals are worded for labels. A press that was one too many
    /// for the instance is sent again after the wait it names.
    func sayRight(_ id: UUID, _ right: Bool, pause: (Int) async throws -> Void = TrainingLabelHolder.wait) async throws {
        guard !isStale else {
            throw APIError.rejected(message: TrainingText.savedMeanwhile)
        }
        let saved = try await sendRight(id, right, pause: pause)
        stamp = saved.stamp
        if right {
            saidRight.insert(id)
        } else {
            saidRight.remove(id)
        }
        guard let left = saved.unchecked else {
            isStale = true
            return
        }
        unchecked = left
    }

    static func wait(seconds: Int) async throws {
        try await Task.sleep(for: .seconds(seconds))
    }

    private func sendRight(_ id: UUID, _ right: Bool, pause: (Int) async throws -> Void) async throws -> TrainingRightSaved {
        var waits = 0
        while true {
            do {
                return try await service.sayRight(projectId, hold: id, stamp: stamp, right: right)
            } catch APIError.rateLimited(let retryAfter) where waits < 5 {
                waits += 1
                try await pause(max(retryAfter ?? 1, 1))
            } catch APIError.rejected(let message) {
                isStale = TrainingText.isSavedMeanwhile(message) || TrainingText.isHoldGone(message)
                throw APIError.rejected(message: isStale ? TrainingText.savedMeanwhile : message)
            }
        }
    }

    func markStale() {
        isStale = true
    }

    /// After a refused undo: labels saved meanwhile make the held ones old.
    func checkStillCurrent() async {
        if let read = try? await service.draft(projectId), read.stamp != stamp {
            isStale = true
        }
    }

    /// After the instance changed the labels by itself: they are read at the stamp it gave, or the held ones count as old.
    func readChanged(to next: Int) async {
        guard let read = try? await service.draft(projectId), read.stamp == next else {
            isStale = true
            return
        }
        // A drawn curve goes with the outline it drew.
        let shapes = Dictionary(read.holds.map { ($0.id, $0.shape) }) { first, _ in first }
        for hold in holds where shapes[hold.id] != .some(hold.shape) {
            curves[hold.id] = nil
        }
        stamp = next
        holds = read.holds
        unchecked = read.unchecked
        isStale = false
    }

    private func save(_ batch: PanelHoldBatch) async throws -> PanelHoldOutcome {
        guard !isStale else {
            throw APIError.rejected(message: TrainingText.savedMeanwhile)
        }
        let change = draftSave(batch)
        let next = try await send(change)
        remember(batch)
        await readBack(change, stamp: next)
        let savedIds = Dictionary(uniqueKeysWithValues: batch.added.map { (WallPaths.id($0.clientId), $0.clientId) })
        return .saved(PanelHoldSaved(savedIds: savedIds, retired: [], holds: panelHolds))
    }

    /// Whole holds: each update's fields laid over the label held.
    private func draftSave(_ batch: PanelHoldBatch) -> TrainingDraftSave {
        let held = Dictionary(holds.map { ($0.id, $0) }) { first, _ in first }
        return TrainingDraftSave(
            stamp: stamp,
            added: batch.added.map(TrainingLabelHold.init(added:)),
            updated: batch.updated.compactMap { update in held[update.id]?.updated(by: update) },
            deleted: batch.deleted)
    }

    /// The stamp the instance gave the save. A refusal is worded for labels, not for a wall's panel.
    private func send(_ change: TrainingDraftSave) async throws -> Int {
        do {
            return try await service.saveDraft(projectId, change).stamp
        } catch APIError.status(let code) where code < 500 {
            throw APIError.rejected(message: TrainingText.message(for: APIError.status(code)))
        } catch APIError.rejected(let message) {
            isStale = TrainingText.isSavedMeanwhile(message)
            throw APIError.rejected(message: isStale ? TrainingText.savedMeanwhile : message)
        }
    }

    private func remember(_ batch: PanelHoldBatch) {
        for add in batch.added {
            curves[add.clientId] = add.shapeControlPoints
        }
        for update in batch.updated {
            if let outline = update.outline {
                curves[update.id] = outline.control
            }
        }
    }

    /// Reads the labels again. They count only at the stamp our save was given; labels saved since, or a failed read,
    /// leave the held ones with our changes, at our stamp.
    private func readBack(_ change: TrainingDraftSave, stamp next: Int) async {
        let read = try? await service.draft(projectId)
        stamp = next
        if let read, read.stamp == next {
            holds = read.holds
            unchecked = read.unchecked
            return
        }
        let updated = Dictionary(change.updated.map { ($0.id, $0) }) { first, _ in first }
        let deleted = Set(change.deleted)
        holds = holds.filter { !deleted.contains($0.id) }.map { updated[$0.id] ?? $0 } + change.added
        unchecked = unchecked.filter { !deleted.contains($0) && updated[$0] == nil }
    }
}
