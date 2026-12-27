import Foundation

/// Climbing by grade, in no place.
extension ActivityViewModel {
    static let sessionChanged = "Your session changed in the meantime, so nothing was started. Please try again."

    /// Starts a session by grade in place of the one the sheet showed, nil for none; whether one now runs. The start ends
    /// an open session, so the instance is asked first: only the one that was shown is ended.
    func startGradeSession(replacing shown: ClimbingSession?) async -> Bool {
        do {
            let live = try await service.activeSession()
            guard live?.id == shown?.id else {
                await reloadSession()
                notice = Self.sessionChanged
                return false
            }
            _ = try await service.startGradeSession(clientRequestId: UUID())
            if let live {
                HealthEndedSession(start: live.startedAt, end: .now).post()
            }
            await reloadSession()
            return true
        } catch {
            if !(await asksAboutPast(after: error, again: { await self.startGradeSession(replacing: shown) })) {
                notice = Self.startMessage(for: error)
            }
            // The start may have arrived with its answer lost: the page then shows it.
            NotificationCenter.default.post(name: .climbingSessionChanged, object: nil)
            return false
        }
    }

    /// What a refused start says: the instance's own sentence, for one that is refused because a past session is open.
    static func startMessage(for error: any Error) -> String {
        if case APIError.rejected(let message) = error {
            return message
        }
        return ActivityError.message(for: error, doing: "start the session")
    }

    /// A past session was added, or may have been when its answer was lost: the page reads again, and "Save to Health"
    /// hears of it.
    func finished(_ past: PastSessionModel) async {
        past.ended?.post()
        await reloadSession()
    }

    /// Asked once: an older instance has no climbs by grade, and "Log by grade" is not offered there.
    func askForGrades() async {
        if takesGrades == nil {
            takesGrades = try? await service.takesGradeClimbs()
        }
    }

    private func reloadSession() async {
        NotificationCenter.default.post(name: .climbingSessionChanged, object: nil)
        await load()
    }
}
