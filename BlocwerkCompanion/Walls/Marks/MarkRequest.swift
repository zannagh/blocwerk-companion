import Foundation

/// The route, method and body of a mark write (the server's `docs/companion-api.md`, "Your marks").
struct MarkRequest: Equatable, Sendable {
    let method: String
    let path: String
    let body: [String: JSONValue]?

    init(_ mark: QueuedMark) {
        let boulder = WallPaths.id(mark.boulderId)
        switch mark.action {
        case .logAttempt(let type, let requestId, let at):
            self.init("POST", "/api/v1/me/attempts", [
                "boulderId": .string(boulder), "type": .string(type.rawValue),
                "clientRequestId": .string(WallPaths.id(requestId)),
                "timestamp": .string(at.formatted(.iso8601)),
            ])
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
        case .addComment(let text, let requestId):
            self.init("POST", "/api/v1/me/comments", [
                "boulderId": .string(boulder), "text": .string(text), "clientRequestId": .string(WallPaths.id(requestId)),
            ])
        }
    }

    private init(_ method: String, _ path: String, _ body: [String: JSONValue]?) {
        self.method = method
        self.path = path
        self.body = body
    }
}
