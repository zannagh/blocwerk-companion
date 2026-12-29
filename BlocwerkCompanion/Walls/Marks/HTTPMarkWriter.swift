import Foundation

/// Sends mark writes with the device key through the instance's API client session. A 401 signs out through the
/// client; a refusal's `{ message, permanent }` decides whether the queue drops the write or keeps it.
struct HTTPMarkWriter: MarkWriter {
    let client: APIClient

    func send(_ mark: QueuedMark) async -> MarkOutcome {
        let built = MarkRequest(mark)
        var request = URLRequest(url: client.baseURL.appending(path: built.path))
        request.httpMethod = built.method
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.identifyApp()
        if let body = built.body {
            request.httpBody = try? JSONEncoder().encode(body)
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        do {
            let authorized = try await client.authorizer.authorize(request)
            let (data, response) = try await client.session.data(for: authorized, delegate: SameOriginRedirects())
            guard let http = response as? HTTPURLResponse else {
                return .retry
            }
            if http.statusCode == 401 {
                await client.onUnauthorized()
                return .signedOut
            }
            UpdateRequiredSignal.observe(status: http.statusCode, body: data)
            let climb = if case .logGrade = mark.action { true } else { false }
            return Self.outcome(status: http.statusCode, body: data, isDelete: mark.action.isDelete, isGradeClimb: climb)
        } catch {
            return .retry
        }
    }

    /// 2xx applied, and a delete's 404 too (it is gone already); a refusal permanent when it says so (or, for the
    /// attempt routes, any 400/403/404); else retry.
    static func outcome(status: Int, body: Data, isDelete: Bool = false, isGradeClimb: Bool = false) -> MarkOutcome {
        if (200..<300).contains(status) || (isDelete && status == 404) {
            return (try? JSONDecoder().decode(SetterAnswer.self, from: body))?.result.notice.map(MarkOutcome.noted) ?? .applied
        }
        // The app is too old for the instance: the write waits for the updated app.
        if status == UpdateRequiredSignal.status {
            return UpdateRequiredSignal.isUpdateRequired(status: status, body: body) ? .needsUpdate : .retry
        }
        let refusal = try? JSONDecoder().decode(MarkRefusal.self, from: body)
        if status == 403, refusal?.code == TermsRefusal.code {
            return .needsTerms
        }
        let permanent = refusal?.permanent ?? [400, 403, 404].contains(status)
        guard permanent else {
            return .retry
        }
        return .permanent(refusal?.message ?? (isGradeClimb ? Self.gradeMessage(for: status) : Self.message(for: status)))
    }

    private static func message(for status: Int) -> String {
        switch status {
        case 403: "You can't do this on this boulder."
        case 404: "This boulder is not there any more."
        default: "The instance refused this change."
        }
    }

    private static func gradeMessage(for status: Int) -> String {
        switch status {
        case 403: "You can't log this climb here."
        case 404: "The gym or session of this climb is not there any more."
        default: "The instance refused this climb."
        }
    }
}
