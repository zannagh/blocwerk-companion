import Foundation

/// The check a change in Health wakes the app for.
extension HealthSaver {
    /// How far back the background check looks: a Watch workout arriving late belongs to a recent session.
    static let recent: TimeInterval = 2 * 86_400

    /// Only removes this account's workouts that another source's climbing workout now covers, over the last two days:
    /// small enough for the time the system gives. Writing, edits and the rest wait for the app to open.
    func checkDuplicates(_ service: any HealthService) async throws {
        try await alone { try await self.removeDuplicates(service) }
    }

    private func removeDuplicates(_ service: any HealthService) async throws {
        let state = try memory.read(service.partition)
        guard store.isAvailable, store.maySave, state.isOn, let since = state.since else {
            return
        }
        var run = try await HealthSaveRun.load(
            service, store, since: since, state: state, now: now(), device: device(), recent: Self.recent)
        try await removeUnfit(&run)
    }
}
