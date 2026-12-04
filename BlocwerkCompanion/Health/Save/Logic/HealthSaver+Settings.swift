import Foundation

/// The settings: the switch, "no other workouts" and removing everything.
extension HealthSaver {
    func status(_ service: any HealthService) async throws -> HealthSaveStatus {
        guard store.isAvailable, try await service.optIn() != nil else {
            return .unavailable
        }
        let state = try memory.read(service.partition)
        guard state.isOn else {
            return .off
        }
        guard store.maySave else {
            return .notAllowed
        }
        return try await seesOverlaps(state) ? .on : .seesNoOthers
    }

    /// Shows Apple's sheet; sessions from today on are written.
    func switchOn(_ service: any HealthService, calendar: Calendar = .current) async throws {
        try await store.requestSaveAccess()
        try memory.update(service.partition) {
            $0.isOn = true
            $0.since = calendar.startOfDay(for: now())
        }
    }

    /// What was written stays in Health.
    func switchOff(_ service: any HealthService) async throws {
        try await alone { try self.memory.update(service.partition) { $0.switchOff() } }
    }

    func confirmNoOtherWorkouts(_ service: any HealthService) throws {
        try memory.update(service.partition) { $0.hasNoOtherWorkouts = true }
    }

    /// Removes every workout this app wrote, for any account and instance, and does not write this account's again.
    @discardableResult
    func removeAll(_ service: any HealthService) async throws -> Int {
        try await alone { try await self.remove(service) }
    }

    private func remove(_ service: any HealthService) async throws -> Int {
        let own = try await store.ownWorkouts(in: nil)
        try memory.update(service.partition) { state in
            for workout in own where workout.sync.instance == service.instanceKey {
                state.records[workout.sync.activity] = HealthSaveRecord(
                    status: .deletedByUser, version: workout.version, start: workout.start)
            }
        }
        let ids = Set(own.map(\.sync))
        try await HealthSaveRun.each(Array(ids)) { try await store.deleteAll($0) }
        return ids.count
    }
}
