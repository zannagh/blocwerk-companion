import Foundation

/// The look-over over the machine API (`/api/walls/{w}/look-over/…`; a linked device key is a writable personal key):
/// the findings, the group actions, and a panel photo's size.
extension APIClient {
    static func lookOverPath(_ wallId: UUID, _ rest: String) -> String {
        "/api/walls/\(WallPaths.id(wallId))/look-over/\(rest)"
    }

    func lookOverFindings(_ wallId: UUID) async throws -> LookOverFindings {
        try await getDocument(Self.lookOverPath(wallId, "findings"))
    }

    func lookOverBulk(_ wallId: UUID, _ kind: LookOverBulkKind, _ body: LookOverBulkRequest) async throws -> LookOverBulkAnswer {
        let data = try await postDocument(Self.lookOverPath(wallId, kind.rawValue), body: body)
        return try DocumentDecoder.decode(LookOverBulkAnswer.self, from: data)
    }

    /// The pixel size of a panel's photo, for judging a tap as the web page does; nil when it has none.
    func lookOverPanelSize(_ wallId: UUID, panelId: UUID) async throws -> LookOverPanelSize? {
        try await getOptional(Self.lookOverPath(wallId, "panel-size?panelId=\(WallPaths.id(panelId))"))
    }
}
