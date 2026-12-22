import Foundation

/// Changing the live session: ending it, its project and keeping it open. A session that turns out to have ended
/// elsewhere goes away without an error.
extension TabBarState {
    /// Ends the live session. Its history entry, if the instance can rate one, is offered for rating.
    func finish(with service: (any ActivityService)?) async {
        guard let service, let live = session, !isEnding else {
            return
        }
        let era = resets
        isEnding = true
        endError = nil
        defer { isEnding = false }
        do {
            let (done, closed) = try await end(live, with: service)
            closed?.post()
            guard resets == era else {
                return
            }
            // A read meanwhile may have dropped it already, or found the next one.
            if session?.id == live.id {
                changed(to: nil)
            }
            if let done, done.canBeRated {
                finished = done
            }
            NotificationCenter.default.post(name: .climbingSessionChanged, object: nil)
        } catch is CancellationError {
            return
        } catch {
            guard resets == era else {
                return
            }
            endError = ActivityError.message(for: error, doing: "end the session")
        }
    }

    /// Ends the session a screen shows. The bar's own copy may be behind it, so it is read again first.
    func finish(
        shown id: UUID, with service: (any ActivityService)?, refresh: () async -> Void
    ) async -> SessionEndResult {
        await refresh()
        guard session?.id == id else {
            return .notShown
        }
        await finish(with: service)
        return endError.map(SessionEndResult.failed) ?? .ended
    }

    /// An instance without `finish` (404) ends whichever session is open, so only while that is this one. Also says
    /// whether this call closed it, rather than finding it ended elsewhere. An answer lost on the way may hide that the
    /// instance did end it: a repeat answers the same, and its end time still tells whether this tap closed it.
    private func end(
        _ live: ClimbingSession, with service: any ActivityService
    ) async throws -> (SessionFinish?, HealthEndedSession?) {
        let asked = Date.now
        do {
            let done = try await finishOnceMore(live, with: service)
            return (done, HealthEndedSession.closed(by: done, askedAt: asked))
        } catch APIError.status(404) {
            guard try await service.activeSession()?.id == live.id else {
                return (nil, nil)
            }
            try await service.endSession()
            return (nil, HealthEndedSession(start: live.startedAt, end: .now))
        }
    }

    /// Asks again once when the answer may have been lost on the way; not when the call was cancelled or never left.
    private func finishOnceMore(_ live: ClimbingSession, with service: any ActivityService) async throws -> SessionFinish {
        do {
            return try await service.finishSession(live)
        } catch let error as URLError where error.code == .timedOut || error.code == .networkConnectionLost {
            return try await service.finishSession(live)
        }
    }

    func setProject(_ boulderId: UUID?, with service: (any ActivityService)?) async {
        guard let service, let live = session, !isSettingProject else {
            return
        }
        isSettingProject = true
        defer { isSettingProject = false }
        await change(live, service: service, doing: "set today's project") {
            try await service.setSessionProject(live.id, boulderId: boulderId)
        }
    }

    /// "Still climbing".
    func keep(with service: (any ActivityService)?) async {
        guard let service, let live = session else {
            return
        }
        await change(live, service: service, doing: "keep the session open") {
            try await service.keepSession(live)
        }
    }

    private func change(
        _ live: ClimbingSession, service: any ActivityService, doing action: String,
        _ work: () async throws -> ClimbingSession
    ) async {
        sessionNotice = nil
        do {
            let answer = try await work()
            if session?.id == live.id {
                changed(to: answer.endedAt == nil ? answer : nil)
            }
        } catch is CancellationError {
            return
        } catch {
            await refused(live, by: service, message: message(for: error, doing: action))
        }
    }

    /// Says why, unless the session is over: then it just goes, or the one started elsewhere takes its place.
    private func refused(_ live: ClimbingSession, by service: any ActivityService, message: String) async {
        guard let current = try? await service.activeSession() as ClimbingSession?? else {
            sessionNotice = message
            return
        }
        guard session?.id == live.id else {
            return
        }
        changed(to: current)
        if current?.id == live.id {
            sessionNotice = message
        }
    }

    private func message(for error: any Error, doing action: String) -> String {
        if case APIError.rejected(let message) = error {
            return message
        }
        return ActivityError.message(for: error, doing: action)
    }
}
