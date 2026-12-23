import Foundation

/// Where the notice about public walls is read and closed: the instance (`APIPublicWallNoticeService`) or a sample.
protocol PublicWallNoticeService: Sendable {
    /// Nil when there is nothing to tell, also from an instance without the route.
    func notice() async throws -> PublicWallNotice?
    /// The person read it. The instance decides from this when visitors may read their comments, so it is only ever
    /// called for their own tap on the text.
    func markSeen(asOf: String) async throws
}
