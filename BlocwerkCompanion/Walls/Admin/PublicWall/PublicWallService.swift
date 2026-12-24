import Foundation

/// The "public wall" setting on one instance. Every change sets a value and answers the setting that holds; none is
/// queued for later.
protocol PublicWallService: Sendable {
    /// Nil where the instance offers nothing: public walls are switched off, or the server is older.
    func setting(wallId: UUID) async throws -> PublicWallSetting?
    func change(wallId: UUID, _ change: PublicWallChange) async throws -> PublicWallSetting
    func showLeaderboard(wallId: UUID, _ shown: Bool) async throws -> PublicWallSetting
}
