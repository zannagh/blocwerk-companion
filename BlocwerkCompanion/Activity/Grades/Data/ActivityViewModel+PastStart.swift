import Foundation

/// A live start refused because a past session is still open for logging: the page asks what to do, as a gym's sheet does.
extension ActivityViewModel {
    /// Whether that was the refusal: the session is then in `blocking`, with the start to repeat, and nothing is said as a
    /// notice. Any other refusal, or a read that fails, is for the caller to say.
    func asksAboutPast(after error: any Error, again: @escaping () async -> Bool) async -> Bool {
        guard case APIError.rejected = error, let open = try? await service.loggingSession() else {
            return false
        }
        (blocking, blockedStart) = (open, again)
        return true
    }

    /// "Finish <day> and start now": closes it for logging, then repeats the start. Whether a session now runs.
    func finishPastAndStart() async -> Bool {
        guard let open = blocking, let start = blockedStart, !isStartingAfterPast else {
            return false
        }
        isStartingAfterPast = true
        do {
            do {
                _ = try await service.finishLogging(open.id)
            } catch APIError.status(404) {}
        } catch {
            isStartingAfterPast = false
            notice = Self.startMessage(for: error)
            return false
        }
        // The bar then drops its red dot.
        NotificationCenter.default.post(name: .climbingSessionChanged, object: nil)
        (blocking, blockedStart) = (nil, nil)
        defer { isStartingAfterPast = false }
        return await start()
    }

    /// "Keep logging": nothing starts.
    func keepLogging() {
        (blocking, blockedStart) = (nil, nil)
    }
}
