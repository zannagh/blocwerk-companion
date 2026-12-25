import Foundation
import Synchronization
@testable import Blocwerk

/// An instance that keeps what holds sit on, as the server does: by the holds' saved ids, or the clientId of a hold added in
/// the same batch.
final class HoldBaseInstance: Sendable {
    static let ids = (1...3).map { UUID(uuidString: "7A000000-0000-4000-8000-00000000000\($0)")! }

    let holds: Mutex<[PanelHold]>
    let batches = Mutex<[PanelHoldBatch]>([])
    /// An older instance takes no base with an added hold.
    let takesBaseWithAdd: Bool
    /// The batch is saved, but its answer does not arrive.
    let losesAnswer = Mutex(false)
    private let saved = Mutex<[UUID: UUID]>([:])

    init(takesBaseWithAdd: Bool = true, bases: [UUID: UUID] = [:]) {
        self.takesBaseWithAdd = takesBaseWithAdd
        holds = Mutex(Self.ids.enumerated().map { index, id in Self.hold(id, x: 0.2 * Double(index + 1), on: bases[id]) })
    }

    static func hold(_ id: UUID, x: Double, radius: Double = 0.02, on base: UUID? = nil, revision: Int = 0) -> PanelHold {
        PanelHold(
            id: id, x: x, y: 0.5, radius: radius, shapePoints: nil, color: "red", hasProposedColor: false, category: "Hand",
            material: nil, handType: nil, isOnKickboard: false, needsReview: false, isVirtual: false, revision: revision,
            stackedOnHoldId: base)
    }

    var stored: [PanelHold] {
        holds.withLock { $0 }
    }

    func base(of id: UUID) -> UUID? {
        stored.first { $0.id == id }?.stackedOnHoldId
    }

    func remove(_ id: UUID) {
        holds.withLock { holds in
            holds.removeAll { $0.id == id }
            for index in holds.indices where holds[index].stackedOnHoldId == id {
                holds[index].stackedOnHoldId = nil
            }
        }
    }

    @MainActor
    func model() async -> HoldEditorModel {
        let model = HoldEditorModel(panelId: UUID(), source: PanelHoldSource(
            load: { _ in self.stored }, save: { _, batch in try self.save(batch) }))
        await model.load()
        return model
    }

    private func save(_ batch: PanelHoldBatch) throws -> PanelHoldOutcome {
        batches.withLock { $0.append(batch) }
        var savedIds: [String: UUID] = [:]
        for add in batch.added {
            let id = saved.withLock { $0[add.clientId] } ?? take(add)
            savedIds[WallPaths.id(add.clientId)] = id
        }
        for update in batch.updated {
            guard let base = update.base else {
                continue
            }
            let on = base.holdId.map { id in saved.withLock { $0[id] } ?? id }
            if let on, !stored.contains(where: { $0.id == on }) {
                return .stopped(PanelHoldStopped(
                    message: "A hold can only sit on another hold of the same photo.", saved: PanelHoldProgress(savedIds: savedIds)))
            }
            if let on, HoldPile(stored.map(EditedHold.init)).wouldLoop(update.id, on: on) {
                return .stopped(PanelHoldStopped(
                    message: "That hold already sits on this one, so this one cannot sit on it.",
                    saved: PanelHoldProgress(savedIds: savedIds)))
            }
            put(update.id, on: on)
        }
        batch.deleted.forEach(remove)
        if losesAnswer.withLock({ $0 }) {
            throw URLError(.networkConnectionLost)
        }
        return .saved(PanelHoldSaved(savedIds: savedIds, retired: [], holds: stored))
    }

    private func take(_ add: PanelHoldAdd) -> UUID {
        let id = UUID()
        let base = takesBaseWithAdd ? add.base.holdId.map { id in saved.withLock { $0[id] } ?? id } : nil
        let known = base.flatMap { base in stored.contains { $0.id == base } ? base : nil }
        saved.withLock { $0[add.clientId] = id }
        holds.withLock { $0.append(Self.hold(id, x: add.x, radius: add.radius, on: known)) }
        return id
    }

    private func put(_ id: UUID, on base: UUID?) {
        holds.withLock { holds in
            for index in holds.indices where holds[index].id == id && holds[index].stackedOnHoldId != base {
                holds[index].stackedOnHoldId = base
                holds[index].revision = (holds[index].revision ?? 0) + 1
            }
        }
    }
}
