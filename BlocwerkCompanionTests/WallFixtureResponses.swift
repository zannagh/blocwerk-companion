import Foundation
import Testing
@testable import Blocwerk

/// A wall's captured documents by route, as an instance serves them to a share link (no reader marks).
enum WallFixtureResponses {
    static func documents(for wallId: UUID) async throws -> [String: Data] {
        let fixtures = FixtureWallDataSource()
        let index = try #require(try await fixtures.fetch(WallPaths.index(wallId)))
        let decoded = try DocumentDecoder.decode(DataDocumentIndex.self, from: index)
        var responses = [WallPaths.index(wallId): index]
        for kind in DataDocumentKind.allCases {
            if let sha = decoded.sha(of: kind) {
                let path = WallPaths.document(wallId, kind: kind, sha: sha)
                responses[path] = try #require(try await fixtures.fetch(path))
            }
        }
        return responses
    }
}
