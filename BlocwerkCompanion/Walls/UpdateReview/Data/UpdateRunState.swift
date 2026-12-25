import Foundation

/// The wall's current panel update (`GET /api/walls/{w}/refresh` or `…/refresh/{r}`), the parts the review and Apply
/// follow: where it is, whether a step is still working, and what it left for the look-over once applied.
struct UpdateRunState: Decodable, Equatable, Identifiable, Sendable {
    let id: UUID
    var status: Int
    var error: String?
    var summaryUpdating = false
    var check3DPending = false
    var fullRevision = false
    var lookOver: UpdateRunLookOver?
    /// The published boulders it puts in the archive, because a hold of theirs is gone.
    var bouldersToArchive: [UpdateArchivedBoulder] = []
    /// How many boulders starting the wall over puts in the archive: all of them, which the instance only names.
    var archivedByStartOver = 0

    static let readyToStart = 2
    static let running = 3
    static let readyToApply = 4
    static let applying = 5
    static let done = 6
    static let failed = 7
    static let discarded = 8

    var waitsForReview: Bool {
        status == Self.readyToApply
    }

    /// Sorting, preparing or applying: read again in a moment.
    var isWorking: Bool {
        status == 1 || status == Self.running || status == Self.applying
    }

    /// It stopped before anything went live: a failed Apply waits for its review again.
    var hasFailed: Bool {
        status == Self.failed
    }

    private enum CodingKeys: String, CodingKey {
        case id, status, error, summaryUpdating, check3DPending, fullRevision, lookOver, summary
    }

    private enum SummaryKeys: String, CodingKey {
        case bouldersToArchive, fullRevision
    }

    init(id: UUID, status: Int) {
        self.id = id
        self.status = status
    }

    init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        status = try c.decode(Int.self, forKey: .status)
        error = try c.decodeIfPresent(String.self, forKey: .error)
        summaryUpdating = try c.decodeIfPresent(Bool.self, forKey: .summaryUpdating) ?? false
        check3DPending = try c.decodeIfPresent(Bool.self, forKey: .check3DPending) ?? false
        fullRevision = try c.decodeIfPresent(Bool.self, forKey: .fullRevision) ?? false
        lookOver = try c.decodeIfPresent(UpdateRunLookOver.self, forKey: .lookOver)
        // Absent or null: no summary yet, or an older server's.
        let summary = try? c.nestedContainer(keyedBy: SummaryKeys.self, forKey: .summary)
        bouldersToArchive = try summary?.decodeIfPresent([UpdateArchivedBoulder].self, forKey: .bouldersToArchive) ?? []
        archivedByStartOver = try summary?.decodeIfPresent(RefreshFullRevision.self, forKey: .fullRevision)?.bouldersArchived.count ?? 0
    }
}
