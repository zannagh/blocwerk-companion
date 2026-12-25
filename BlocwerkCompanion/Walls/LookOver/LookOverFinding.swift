import Foundation

/// One finding of `GET /api/walls/{w}/look-over/findings`: what the group actions need, and in `details` what its card
/// shows and answers.
struct LookOverFinding: Decodable, Equatable, Identifiable, Sendable {
    let id: UUID
    let kind: LookOverKind
    /// 0 open, 1 settled, 2 superseded, 3 closed.
    let status: Int
    let otherHoldId: UUID?
    let confidence: Double?
    let boulders: [LookOverFindingBoulder]
    var holdKept = false
    var keptAtUpdate = false
    var covered = false
    var overlap = 0.0
    var looksUnchanged = false
    var lookPending = false
    var panelId: UUID?
    var spotX = 0.0
    var spotY = 0.0
    var details = LookOverAnswerDetails()

    private enum CodingKeys: String, CodingKey {
        case id, kind, status, otherHoldId, confidence, boulders, holdKept, keptAtUpdate, covered, overlap, looksUnchanged, lookPending, panelId, spotX, spotY
    }

    init(
        id: UUID = UUID(), kind: LookOverKind, status: Int = 0, otherHoldId: UUID? = nil, confidence: Double? = nil,
        boulders: [LookOverFindingBoulder] = [], holdKept: Bool = false, covered: Bool = false, overlap: Double = 0,
        looksUnchanged: Bool = false, lookPending: Bool = false, spotX: Double = 0, spotY: Double = 0, panelId: UUID? = nil
    ) {
        self.id = id
        self.kind = kind
        self.status = status
        self.otherHoldId = otherHoldId
        self.confidence = confidence
        self.boulders = boulders
        self.holdKept = holdKept
        self.covered = covered
        self.overlap = overlap
        self.looksUnchanged = looksUnchanged
        self.lookPending = lookPending
        self.spotX = spotX
        self.spotY = spotY
        self.panelId = panelId
    }

    init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        kind = try c.decode(LookOverKind.self, forKey: .kind)
        status = try c.decode(Int.self, forKey: .status)
        otherHoldId = try c.decodeIfPresent(UUID.self, forKey: .otherHoldId)
        confidence = try c.decodeIfPresent(Double.self, forKey: .confidence)
        boulders = try c.decodeIfPresent([LookOverFindingBoulder].self, forKey: .boulders) ?? []
        holdKept = try c.decodeIfPresent(Bool.self, forKey: .holdKept) ?? false
        keptAtUpdate = try c.decodeIfPresent(Bool.self, forKey: .keptAtUpdate) ?? false
        covered = try c.decodeIfPresent(Bool.self, forKey: .covered) ?? false
        overlap = try c.decodeIfPresent(Double.self, forKey: .overlap) ?? 0
        looksUnchanged = try c.decodeIfPresent(Bool.self, forKey: .looksUnchanged) ?? false
        lookPending = try c.decodeIfPresent(Bool.self, forKey: .lookPending) ?? false
        panelId = try c.decodeIfPresent(UUID.self, forKey: .panelId)
        spotX = try c.decodeIfPresent(Double.self, forKey: .spotX) ?? 0
        spotY = try c.decodeIfPresent(Double.self, forKey: .spotY) ?? 0
        details = try LookOverAnswerDetails(from: decoder)
    }

    var isOpen: Bool {
        status == 0
    }

    /// A hold the update could not find that nobody has answered yet.
    var isMissing: Bool {
        isOpen && holdKept
    }

    /// A hold the update could not find that can be pointed at on its panel's photo. The instance never lists "It is this
    /// hold" or "It is here" among the answers: what takes "Not there any more" takes those.
    var canPointAtPhoto: Bool {
        isMissing && panelId != nil && details.holdId != nil && details.answers.contains(.removeHold)
    }

    /// Asked in the section of holds the update could not find, not as a card.
    var inMissingSection: Bool {
        isMissing || (keptAtUpdate && !isOpen)
    }

    /// A discarded detection the detector was sure of that overlaps no hold and is on no marker: likely a missed hold.
    var isLikelyMissed: Bool {
        isOpen && looksMissed
    }

    /// The same, answered or not. The detector is often sure of a printed marker, so one on a marker never is.
    var looksMissed: Bool {
        kind == .discardedDetection && (confidence ?? 0) >= 0.9 && overlap < 0.05 && details.discardReason != "OnMarkerInNewPhoto"
    }

    /// What "open" counts, as on the web and the server: of the discarded detections only the likely missed ones.
    var countsAsOpen: Bool {
        isOpen && (kind != .discardedDetection || isLikelyMissed)
    }

    /// A discarded detection a live hold mostly covers: probably a second detection of that hold.
    var isProbablyDuplicate: Bool {
        isOpen && kind == .discardedDetection && overlap >= 0.5
    }

    var isUnused: Bool {
        boulders.isEmpty
    }
}
