import Foundation

extension DebugLaunch {
    /// `-bwRefusedTraining YES`: `seat` has a hangboard session the instance refused, kept once per launch.
    @MainActor
    static func keepRefusedTraining(for seat: TrainingSeat) {
        #if DEBUG
        guard UserDefaults.standard.bool(forKey: "bwRefusedTraining"), seat.reader.isKnown, !keptRefusedTraining else {
            return
        }
        keptRefusedTraining = true
        let last = Date.now.addingTimeInterval(-26 * 3600)
        let draft = HangboardDraft(
            edgeSize: 20, weight: 5, sets: [12, 10, 9], clientRequestId: UUID(), revision: 3,
            firstSetAt: last.addingTimeInterval(-600), lastSetAt: last)
        let store = TrainingDraftStore()
        store.remove(instance: seat.instance) { $0.refused != nil }
        store.save(draft, instance: seat.instance, reader: seat.reader)
        store.refuse(
            draft.clientRequestId, revision: 3, TrainingRefusal(reason: "A session can last a day at most."), instance: seat.instance)
        #endif
    }

    #if DEBUG
    @MainActor private static var keptRefusedTraining = false
    #endif
}
