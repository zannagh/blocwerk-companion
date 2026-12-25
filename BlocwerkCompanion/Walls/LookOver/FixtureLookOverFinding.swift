#if DEBUG
import Foundation

/// One finding of the debug look-over, with what its answer changes.
struct FixtureLookOverFinding {
    let id = UUID()
    let kind: LookOverKind
    var colour = "grey"
    var boulders: [String] = []
    var holdKept = false
    var covered = false
    var looksUnchanged = false
    var otherHoldId: UUID?
    var confidence: Double?
    var overlap = 0.0
    var answer: LookOverAnswerKind?
    var movedBoulders: Int?
    var panelId: UUID?
    /// The hold "It is this hold" named.
    var targetId: UUID?
    private let boulderIds = (0..<4).map { _ in UUID() }

    var json: [String: Any] {
        var json: [String: Any] = [
            "id": id.uuidString, "kind": kind.rawValue, "status": answer == nil ? 0 : 1, "holdId": id.uuidString, "holdName": colour,
            "hasOld": true, "answers": answers.map(\.rawValue), "holdKept": holdKept && answer == nil, "keptAtUpdate": holdKept,
            "covered": covered, "looksUnchanged": looksUnchanged, "overlap": overlap,
            "boulders": zip(boulderIds, boulders).map { ["id": $0.uuidString, "name": $1] },
            "canUndo": answer == .settle || answer == .addHold,
        ]
        json["otherHoldId"] = (targetId ?? otherHoldId)?.uuidString
        if let panelId {
            let spot = FixtureLookOverPhoto.spot(of: colour)
            json["panelId"] = panelId.uuidString
            json["spotX"] = spot.x
            json["spotY"] = spot.y
            json["canReassign"] = answer == nil && !DebugLaunch.isModerator
        }
        json["confidence"] = confidence
        json["answer"] = answer?.rawValue
        json["answeredBy"] = answer.map { _ in "Sam" }
        json["newHoldBoulders"] = movedBoulders
        return json
    }

    private var answers: [LookOverAnswerKind] {
        switch kind {
        case .unsureMatch: [.settle, .differentHold]
        case .discardedDetection: [.settle, .addHold]
        case .notFound: [.settle, .removeHold]
        default: [.settle, .useNewHold, .removeHold]
        }
    }
}
#endif
