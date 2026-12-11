import Foundation

/// The one review of a prepared wall update (`GET /api/walls/{w}/refresh/{r}/review`): the panels, every item to check
/// in the order it is asked about, and the counts. Only while the run waits for its Apply (status 4).
struct UpdateReview: Codable, Equatable, Sendable {
    let refreshId: UUID
    var sessionId: UUID?
    /// The version of the summary Apply would promote (nil while none is made).
    var decisionsVersion: String?
    /// The summary is being made again after an answer: Apply waits for it.
    var summaryUpdating = false
    /// The re-photographed panels, centre first.
    var panels: [ReviewPanel] = []
    var items: [ReviewItem] = []
    var counts: ReviewCounts

    private enum CodingKeys: String, CodingKey {
        case refreshId, sessionId, decisionsVersion, summaryUpdating, panels, items, counts
    }

    init(refreshId: UUID, items: [ReviewItem], panels: [ReviewPanel] = []) {
        self.refreshId = refreshId
        self.items = items
        self.panels = panels
        counts = .of(items)
    }

    init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        refreshId = try c.decode(UUID.self, forKey: .refreshId)
        sessionId = try c.decodeIfPresent(UUID.self, forKey: .sessionId)
        decisionsVersion = try c.decodeIfPresent(String.self, forKey: .decisionsVersion)
        summaryUpdating = try c.decodeIfPresent(Bool.self, forKey: .summaryUpdating) ?? false
        panels = try c.decodeIfPresent([ReviewPanel].self, forKey: .panels) ?? []
        items = try c.decodeIfPresent([ReviewItem].self, forKey: .items) ?? []
        counts = try c.decodeIfPresent(ReviewCounts.self, forKey: .counts) ?? .of(items)
    }
}
