import Foundation

/// The setter routes for a device key (lane D's `POST`/`PUT /api/v1/walls/{w}/boulders`), with the bodies of the
/// web's offline create and revise (`CreateBoulderRequest`, `ReviseBoulderRequest`): the same fields, holds as
/// `{ holdId, type, usage }` with the roles by name, and a `clientRequestId` so a replay is stored once.
enum SetterRequest {
    static func create(_ draft: BoulderDraft, wallId: UUID, requestId: UUID) -> (String, String, [String: JSONValue]) {
        var body = fields(of: draft, requestId: requestId)
        body["id"] = .string(WallPaths.id(draft.id))
        body["wallId"] = .string(WallPaths.id(wallId))
        body["isDraft"] = .bool(draft.isDraft)
        body["variantOfBoulderId"] = .optional(draft.variantOf.map(WallPaths.id))
        return ("POST", "/api/v1/walls/\(WallPaths.id(wallId))/boulders", body)
    }

    static func revise(_ draft: BoulderDraft, wallId: UUID, requestId: UUID) -> (String, String, [String: JSONValue]) {
        var body = fields(of: draft, requestId: requestId)
        // An empty foot colour clears the rule on a revise; null would leave it as it was.
        body["footColorOnly"] = .string(draft.footColorOnly ?? "")
        return ("PUT", "/api/v1/walls/\(WallPaths.id(wallId))/boulders/\(WallPaths.id(draft.id))", body)
    }

    private static func fields(of draft: BoulderDraft, requestId: UUID) -> [String: JSONValue] {
        [
            "clientRequestId": .string(WallPaths.id(requestId)),
            "name": .string(draft.name),
            "grade": .optional(draft.grade),
            "kickboardFootholdsOn": .bool(draft.kickboardFootholdsOn),
            "handsFollowFeet": .bool(draft.handsFollowFeet),
            "footColorOnly": .optional(draft.footColorOnly),
            "noMatch": .bool(draft.noMatch),
            "customRule": .optional(draft.customRule),
            "styles": .number(Double(draft.styles)),
            "holds": .array(draft.holds.map { hold in
                .object([
                    "holdId": .string(WallPaths.id(hold.holdId)),
                    "type": .string(hold.type.rawValue),
                    "usage": .string(hold.usage.rawValue),
                ])
            }),
        ]
    }
}
