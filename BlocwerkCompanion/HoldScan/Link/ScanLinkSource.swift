import Foundation

/// Where linking a scan reads and writes: the active instance, or a wall from memory on the debug samples.
struct ScanLinkSource: Sendable {
    /// The instance's cache partition, and its host for the words.
    let instance: String
    let host: String
    /// The walls whose holds the reader may edit.
    let walls: @Sendable () async throws -> [MeWall]
    /// The products the wall's holds are.
    let wallProducts: @Sendable (_ wallId: UUID) async throws -> [HoldsDocumentProduct]
    /// The search over all products.
    let search: @Sendable (_ wallId: UUID) -> HoldProductSource
    /// The product as the wall shows it, with no shared one in its place: a wall that cannot be read fails.
    var wallProduct: @Sendable (_ wallId: UUID, _ productId: UUID) async throws -> HoldProduct
    var send: @Sendable (_ glb: Data, _ link: HoldScanLink) async throws -> HoldProduct
    /// False when the server has another shape there by now.
    let remove: @Sendable (_ link: HoldScanLink) async throws -> Bool
    /// What draws the products' pictures.
    let pictures: (any WallDataSource)?

    static func instance(_ client: APIClient) -> ScanLinkSource {
        let data = HTTPWallDataSource(client: client)
        return ScanLinkSource(
            instance: WallCaches.partition(for: client.baseURL), host: client.baseURL.host() ?? "",
            walls: {
                try await client.get(WallPaths.meWalls, as: [MeWall].self).filter { $0.mayEditHolds == true }
            },
            wallProducts: { try await data.wall($0).holds?.products ?? [] },
            search: { HoldProductSource.instance(client, wallId: $0) },
            wallProduct: { try await client.worded("GET", WallPaths.wallHoldProduct($1, wallId: $0)) },
            send: {
                try await client.putHoldModel($0, wallId: $1.wallId, productId: $1.productId, setMember: $1.setMemberId)
            },
            remove: {
                try await client.removeHoldModel(
                    wallId: $0.wallId, productId: $0.productId, setMember: $0.setMemberId, sha256: $0.sha256 ?? "")
            },
            pictures: data)
    }
}
