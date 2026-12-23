import Foundation

/// The setter routes for a device key (`POST`/`PUT /api/v1/walls/{w}/boulders`). A create sends the web's offline
/// `CreateBoulderRequest`; a revise sends the device `PUT` body, where an absent field stays as it is and an empty one
/// clears it. Holds go as `{ holdId, type, usage }` with the roles by name, and a `clientRequestId` (required on both)
/// makes a replay happen once. The answer is `{ applied, clientRequestId, result }` or `{ message, permanent }`, which
/// `HTTPMarkWriter` reads as for marks.
enum SetterRequest {
    static func create(_ draft: BoulderDraft, wallId: UUID, requestId: UUID) -> (String, String, [String: JSONValue]) {
        var body = allFields(of: draft)
        body["clientRequestId"] = .string(WallPaths.id(requestId))
        body["id"] = .string(WallPaths.id(draft.id))
        body["wallId"] = .string(WallPaths.id(wallId))
        body["isDraft"] = .bool(draft.isDraft)
        body["variantOfBoulderId"] = .optional(draft.variantOf.map(WallPaths.id))
        // A new boulder has no lap grades to remove.
        if body["lapGrades"] == .array([]) {
            body["lapGrades"] = nil
        }
        if let setters = draft.setters {
            body["setters"] = ids(setters)
        }
        return ("POST", "/api/v1/walls/\(WallPaths.id(wallId))/boulders", body)
    }

    /// The fields that differ from `original` (the boulder as the form loaded it), or all of them without one.
    /// Holds go when they changed, and always for a draft, whose holds the server needs on every save. Setters are
    /// never sent: the app has no picker for them, so the boulder keeps its own.
    static func revise(
        _ draft: BoulderDraft, original: BoulderDraft?, wallId: UUID, requestId: UUID
    ) -> (String, String, [String: JSONValue]) {
        var body = allFields(of: draft).filter { key, value in
            guard let original else {
                return true
            }
            return key == "holds" ? false : allFields(of: original)[key] != value
        }
        // On a revise null means "unchanged", so a field cleared in the form goes empty.
        for key in ["grade", "footColorOnly", "customRule"] where body[key] == .null {
            body[key] = .string("")
        }
        if original == nil || draft.holds != original?.holds || draft.isDraft || original?.isDraft == true
            || draft.confirmsHolds == true {
            body["holds"] = holds(of: draft)
        }
        // The styles the form knows go with them, so a style it could not show stays on the boulder.
        if body["styles"] != nil, let known = draft.knownStyles {
            body["knownStyles"] = .number(Double(known))
        }
        if body["holdTypes"] != nil, let known = draft.knownHoldTypes {
            body["knownHoldTypes"] = .number(Double(known))
        }
        // Setters only once the reader ticked some: the app cannot read the current list to start from.
        if let setters = draft.setters, setters != original?.setters {
            body["setters"] = ids(setters)
        }
        body["clientRequestId"] = .string(WallPaths.id(requestId))
        return ("PUT", "/api/v1/walls/\(WallPaths.id(wallId))/boulders/\(WallPaths.id(draft.id))", body)
    }

    private static func allFields(of draft: BoulderDraft) -> [String: JSONValue] {
        var fields: [String: JSONValue] = [
            "name": .string(draft.name),
            "grade": .optional(draft.grade),
            "kickboardFootholdsOn": .bool(draft.kickboardFootholdsOn),
            "handsFollowFeet": .bool(draft.handsFollowFeet),
            "footColorOnly": .optional(draft.footColorOnly),
            "noMatch": .bool(draft.noMatch),
            "customRule": .optional(draft.customRule),
            "styles": .number(Double(draft.styles)),
            "holds": holds(of: draft),
        ]
        if let lapGrades = draft.lapGrades {
            fields["lapGrades"] = .array(lapGrades.map { .string($0) })
        }
        if let holdTypes = draft.holdTypes {
            fields["holdTypes"] = .array(holdTypes.map { .string($0) })
        }
        return fields
    }

    private static func ids(_ ids: [UUID]) -> JSONValue {
        .array(ids.map { .string(WallPaths.id($0)) })
    }

    private static func holds(of draft: BoulderDraft) -> JSONValue {
        .array(draft.holds.map { hold in
            .object([
                "holdId": .string(WallPaths.id(hold.holdId)),
                "type": .string(hold.type.rawValue),
                "usage": .string(hold.usage.rawValue),
            ])
        })
    }
}
