import Foundation

/// `GET /api/walls/{w}/refresh/{r}/summary`: where the run is, whether Apply may run, and the version Apply must name.
struct RefreshSummaryRead: Decodable, Equatable, Sendable {
    let refreshId: UUID
    /// The run's status (`UpdateRunStatus`).
    var status: Int
    var canApply = false
    var decisionsVersion: String?
    var summary: RefreshSummary?
    var error: String?
    /// A check against this visit's new 3D model is still due: Apply waits for it.
    var check3DPending = false

    private enum CodingKeys: String, CodingKey {
        case refreshId, status, canApply, decisionsVersion, summary, error, check3DPending
    }

    init(refreshId: UUID, status: Int, canApply: Bool, decisionsVersion: String?, summary: RefreshSummary?) {
        self.refreshId = refreshId
        self.status = status
        self.canApply = canApply
        self.decisionsVersion = decisionsVersion
        self.summary = summary
    }

    init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        refreshId = try c.decode(UUID.self, forKey: .refreshId)
        status = try c.decode(Int.self, forKey: .status)
        canApply = try c.decodeIfPresent(Bool.self, forKey: .canApply) ?? false
        decisionsVersion = try c.decodeIfPresent(String.self, forKey: .decisionsVersion)
        summary = try c.decodeIfPresent(RefreshSummary.self, forKey: .summary)
        error = try c.decodeIfPresent(String.self, forKey: .error)
        check3DPending = try c.decodeIfPresent(Bool.self, forKey: .check3DPending) ?? false
    }
}
