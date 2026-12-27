import Foundation

/// The live climbing session: start on a wall, end it.
extension ActivityViewModel {
    /// The walls a session can start on; the sheet shows the failure itself.
    func loadWalls() async throws -> [MeWall] {
        try await service.walls()
    }

    static let alreadyRunning = "A session is already running. End it before you start a new one."

    /// Whether the session started; the sheet then opens its wall, as the web does.
    @discardableResult
    func startSession(on wall: MeWall) async -> Bool {
        await startUnlessRunning(says: Self.startMessage(for:), again: { await self.startSession(on: wall) }) {
            _ = try await service.startSession(wallId: wall.id, clientRequestId: startRequestId)
            startRequestId = UUID()
        }
    }

    /// The same in a gym.
    @discardableResult
    func startSession(in gym: Gym) async -> Bool {
        await startUnlessRunning(says: GymSessionModel.message(for:), again: { await self.startSession(in: gym) }) {
            try await startOnce(inGym: gym.id)
        }
    }

    /// A start ends the session that runs, so the instance is asked first: this page may be older than a session started
    /// elsewhere. Without an answer nothing starts.
    private func startUnlessRunning(
        says message: (any Error) -> String, again: @escaping () async -> Bool, _ start: () async throws -> Void
    ) async -> Bool {
        do {
            guard try await service.activeSession() == nil else {
                // It may be this page's own start whose answer was lost: the next start must not repeat that one.
                startRequestId = UUID()
                gymStartRequestIds = [:]
                NotificationCenter.default.post(name: .climbingSessionChanged, object: nil)
                await load()
                notice = Self.alreadyRunning
                return false
            }
            try await start()
            NotificationCenter.default.post(name: .climbingSessionChanged, object: nil)
            await load()
            return true
        } catch {
            if !(await asksAboutPast(after: error, again: again)) {
                notice = message(error)
            }
            return false
        }
    }

    /// Each gym has its own key, so a lost start in one is never repeated for another. A repeated key is answered with the
    /// session it started, also when that one is over by now: then nothing was started, and a new key is sent.
    private func startOnce(inGym gymId: UUID) async throws {
        let key = gymStartRequestIds[gymId] ?? UUID()
        gymStartRequestIds[gymId] = key
        if try await service.startGymSession(gymId: gymId, clientRequestId: key).endedAt != nil {
            let fresh = UUID()
            gymStartRequestIds[gymId] = fresh
            _ = try await service.startGymSession(gymId: gymId, clientRequestId: fresh)
        }
        gymStartRequestIds[gymId] = nil
    }

    /// Ends whichever session is open. Only one a fresh read found open counts as closed here: the page's copy may be
    /// of a session ended elsewhere meanwhile.
    func endSession() async {
        do {
            let open = try await service.activeSession()
            try await service.endSession()
            if let open {
                HealthEndedSession(start: open.startedAt, end: .now).post()
            }
            NotificationCenter.default.post(name: .climbingSessionChanged, object: nil)
            await load()
        } catch {
            notice = ActivityError.message(for: error, doing: "end the session")
        }
    }
}
