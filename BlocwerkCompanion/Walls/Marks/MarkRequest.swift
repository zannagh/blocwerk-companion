import Foundation

/// The route, method and body of a mark write (the server's `docs/companion-api.md`, "Your marks").
struct MarkRequest: Equatable, Sendable {
    let method: String
    let path: String
    let body: [String: JSONValue]?

    init(_ mark: QueuedMark) {
        let boulder = WallPaths.id(mark.boulderId)
        switch mark.action {
        case .logAttempt(let type, let requestId, let at, let laps, let pastSessionId):
            var body: [String: JSONValue] = [
                "boulderId": .string(boulder), "type": .string(type.rawValue),
                "clientRequestId": .string(WallPaths.id(requestId)),
            ]
            // The instance dates a tick of a past session itself, and refuses both together.
            if let pastSessionId {
                body["pastSessionId"] = .string(WallPaths.id(pastSessionId))
            } else {
                body["timestamp"] = .string(at.formatted(.iso8601))
            }
            body["laps"] = laps.map { .number(Double($0)) }
            self.init("POST", "/api/v1/me/attempts", body)
        case .setRating(let stars?):
            self.init("POST", "/api/v1/me/ratings", ["boulderId": .string(boulder), "stars": .number(Double(stars))])
        case .setRating(nil):
            self.init("DELETE", "/api/v1/me/ratings/\(boulder)", nil)
        case .setFavorite(let on):
            self.init("POST", "/api/v1/me/favorites", ["boulderId": .string(boulder), "favorite": .bool(on)])
        case .setProject(let on):
            self.init("POST", "/api/v1/me/projects", ["boulderId": .string(boulder), "project": .bool(on)])
        case .deleteAttempt(let id):
            self.init("DELETE", "/api/v1/me/attempts/\(WallPaths.id(id))", nil)
        case .deleteComment(let id):
            self.init("DELETE", "/api/v1/me/comments/\(WallPaths.id(id))", nil)
        case .createBoulder(let draft, let requestId):
            self.init(SetterRequest.create(draft, wallId: mark.wallId, requestId: requestId))
        case .reviseBoulder(let draft, let original, let requestId):
            self.init(SetterRequest.revise(draft, original: original, wallId: mark.wallId, requestId: requestId))
        case .logGrade(let grade, let type, let gymId, let sessionId, let requestId, let at):
            var body: [String: JSONValue] = [
                "grade": .string(grade), "type": .string(type.rawValue),
                "clientRequestId": .string(WallPaths.id(requestId)),
            ]
            // With a session and no time, the instance takes the session's start.
            if let sessionId {
                body["sessionId"] = .string(WallPaths.id(sessionId))
            } else {
                body["loggedAt"] = .string(at.formatted(.iso8601))
            }
            self.init("POST", ActivityPaths.climbs(gymId: gymId), body)
        case .addComment(let text, let requestId):
            self.init("POST", "/api/v1/me/comments", [
                "boulderId": .string(boulder), "text": .string(text), "clientRequestId": .string(WallPaths.id(requestId)),
            ])
        }
    }

    private init(_ built: (String, String, [String: JSONValue])) {
        self.init(built.0, built.1, built.2)
    }

    private init(_ method: String, _ path: String, _ body: [String: JSONValue]?) {
        self.method = method
        self.path = path
        self.body = body
    }
}
