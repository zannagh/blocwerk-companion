#if DEBUG
import Foundation

/// The debug look-over: findings for every group action, changed by answers, Undo, group actions and Finish.
struct FixtureLookOverWall {
    private(set) var findings = Self.start
    private var isPending = true
    private var movedSpots: [UUID: CGPoint] = [:]

    var document: [String: Any] {
        ["state": state, "findings": findings.map(\.json)]
    }

    private var state: [String: Any] {
        [
            "pending": isPending, "openFindings": findings.count { $0.answer == nil }, "canLookOver": true,
            "bouldersMarked": 3, "moreBoulders": 0, "missingHolds": findings.count { $0.holdKept && $0.answer == nil },
        ]
    }

    func colour(of id: String) -> String {
        findings.first { WallPaths.id($0.id) == id }?.colour ?? "grey"
    }

    /// The photo's holds: the found ones, and those asked about, which are kept until answered and lie where they were,
    /// or where "It is here" put them.
    var panelHolds: [[String: Any]] {
        let asked = findings.filter { $0.panelId != nil }.compactMap { finding -> [String: Any]? in
            guard finding.answer == nil || finding.answer == .moved || finding.answer == .settle else {
                return nil
            }
            let spot = movedSpots[finding.id] ?? FixtureLookOverPhoto.spot(of: finding.colour)
            return FixtureLookOverPhoto.json(
                FixtureLookOverPhoto.hold(finding.id, finding.colour, at: spot), kept: finding.answer == nil)
        }
        return FixtureLookOverPhoto.found.map { FixtureLookOverPhoto.json($0, kept: false) } + asked
    }

    /// The answer of a write: `route` is the path below `look-over/`.
    mutating func write(_ route: [String], body: [String: Any]) -> [String: Any] {
        if route == ["finish"] {
            isPending = false
        } else if route.first == "findings", route.count == 3 {
            answer(route[1], undo: route[2] == "undo", body: body)
        } else {
            let ids = Set(body["findingIds"] as? [String] ?? [])
            let answer: LookOverAnswerKind = route == ["remove-unused"] ? .removeHold : route == ["add-detections"] ? .addHold : .settle
            var settled = 0
            for at in findings.indices where ids.contains(WallPaths.id(findings[at].id)) && findings[at].answer == nil {
                findings[at].answer = answer
                settled += 1
            }
            return ["result": ["settled": settled, "asked": ids.count], "state": state]
        }
        return state
    }

    private mutating func answer(_ id: String, undo: Bool, body: [String: Any]) {
        guard let at = findings.firstIndex(where: { WallPaths.id($0.id) == id }) else {
            return
        }
        let named = body["answer"] as? String
        let given = [LookOverAnswerKind.settle, .differentHold, .removeHold, .useNewHold, .reassign, .moved, .addHold]
            .first { $0.name == named }
        findings[at].targetId = (body["targetHoldId"] as? String).flatMap(UUID.init)
        if let spot = body["spot"] as? [String: Any], let x = spot["x"] as? Double, let y = spot["y"] as? Double {
            movedSpots[findings[at].id] = CGPoint(x: x, y: y)
        }
        let moved = (body["newHoldBoulderIds"] as? [String])?.count
        findings[at].answer = undo ? nil : moved == 0 ? .removeHold : given
        findings[at].movedBoulders = undo || moved == 0 ? nil : moved
    }

    private static let newHold = UUID()

    private static var start: [FixtureLookOverFinding] {
        missing + [
            FixtureLookOverFinding(kind: .replacedByOther, colour: "red", boulders: ["Moonwalk", "Left Arete", "Old Friend"]),
            FixtureLookOverFinding(kind: .unsureMatch, colour: "yellow", boulders: ["Moonwalk", "Kante", "Sunrise"]),
            FixtureLookOverFinding(kind: .unsureMatch, colour: "green", boulders: ["Moonwalk"]),
            FixtureLookOverFinding(kind: .unsureMatch, colour: "blue", boulders: ["Kante"]),
            FixtureLookOverFinding(kind: .unsureMatch, colour: "pink"),
            FixtureLookOverFinding(kind: .unsureMatch, colour: "black"),
            FixtureLookOverFinding(kind: .discardedDetection, colour: "blue", confidence: 0.95),
            FixtureLookOverFinding(kind: .discardedDetection, colour: "green", confidence: 0.93, overlap: 0.01),
            FixtureLookOverFinding(kind: .discardedDetection, colour: "yellow", confidence: 0.6, overlap: 0.8),
            FixtureLookOverFinding(kind: .discardedDetection, colour: "pink", confidence: 0.7, overlap: 0.7),
        ]
    }

    private static var missing: [FixtureLookOverFinding] {
        let onOneHold = (0..<3).map { _ in
            FixtureLookOverFinding(kind: .sameSpot, colour: "white", holdKept: true, covered: true, otherHoldId: newHold)
        }
        let panel = UUID()
        let notFound = [
            FixtureLookOverFinding(kind: .notFound, colour: "purple", boulders: ["Moonwalk", "Kante"], holdKept: true),
            FixtureLookOverFinding(kind: .notFound, colour: "orange", boulders: ["Sunrise"], holdKept: true),
            FixtureLookOverFinding(kind: .notFound, colour: "black", holdKept: true, looksUnchanged: true),
            FixtureLookOverFinding(kind: .notFound, colour: "blue", holdKept: true, looksUnchanged: true),
        ]
        return notFound.map { finding in
            var onPhoto = finding
            onPhoto.panelId = panel
            return onPhoto
        } + onOneHold
    }
}
#endif
