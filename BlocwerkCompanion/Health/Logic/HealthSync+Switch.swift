import Foundation

/// The "Use workouts from Health" switch, and how much it has done.
extension HealthSync {
    func status(_ service: any HealthService) async throws -> HealthStatus {
        guard source.isAvailable else {
            return .unavailable
        }
        try? await finishSwitchOff(service)
        let state = memory.read(service.partition)
        if state.pendingOff == true {
            return .offPending
        }
        do {
            guard let optIn = try await service.optIn() else {
                return .unavailable
            }
            if !optIn.enabled {
                return .off
            }
            return state.isOn ? .on : .offHere
        } catch where state.isOn {
            // Unreachable: the switch stays, so it can be switched off.
            return .on
        }
    }

    func switchOn(_ service: any HealthService) async throws {
        try await source.requestAccess()
        let optIn = try await service.setOptIn(true)
        let started = now()
        try memory.update(service.partition) { state in
            state.isOn = true
            state.pendingOff = nil
            state.onSince = started
            state.optedIn = optIn.since
        }
    }

    /// Off on this device at once. The instance deletes its Health times and ratings now, or on a later run when it
    /// cannot be reached (false). Health itself is not touched.
    @discardableResult
    func switchOff(_ service: any HealthService) async throws -> Bool {
        let optedIn = memory.read(service.partition).optedIn
        try memory.update(service.partition) { $0 = HealthMemoryState(optedIn: optedIn, pendingOff: true) }
        do {
            try await finishSwitchOff(service)
        } catch {
            return false
        }
        return true
    }

    /// Tells the instance about a switch-off it has not heard of, unless the account was switched on anew since.
    func finishSwitchOff(_ service: any HealthService) async throws {
        guard memory.read(service.partition).pendingOff == true, let optIn = try await service.optIn() else {
            return
        }
        // Read again: it may have been switched on here while the instance answered.
        let state = memory.read(service.partition)
        guard state.pendingOff == true else {
            return
        }
        if optIn.enabled, isSame(state.optedIn, optIn.since) {
            _ = try await service.setOptIn(false)
        }
        try memory.update(service.partition) { $0.pendingOff = nil }
    }

    /// To the second: the instance need not write the same instant with the same digits every time.
    private func isSame(_ seen: Date?, _ found: Date?) -> Bool {
        guard let seen, let found else {
            return true
        }
        return abs(seen.timeIntervalSince(found)) < 1
    }

    /// How many activities of the time looked at take their times from Health; nil while off.
    func timedActivities(_ service: any HealthService) async throws -> (count: Int, since: Date)? {
        guard let since = try await window(service) else {
            return nil
        }
        return (try await service.activities(since: since).count(where: \.usesHealth), since)
    }
}
