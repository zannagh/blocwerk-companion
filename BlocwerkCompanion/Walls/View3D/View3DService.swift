import Foundation

/// The 3D view of a wall: whether it has one, and a viewer URL for the web view.
protocol View3DService: Sendable {
    func status(_ wallId: UUID) async throws -> View3DStatus
    func session(_ wallId: UUID, boulderId: UUID?) async throws -> View3DSession
}
