import Foundation

/// The instance's routes on the offline client's data path.
enum WallPaths {
    /// The offline web client's list of the reader's walls (cookie sessions; what the fixtures were captured from).
    static let cacheSummary = "/api/me/cache-summary"

    /// The reader's walls for a device key, in the web's My Walls order.
    static let meWalls = "/api/v1/me/walls"

    static func index(_ wallId: UUID) -> String {
        "/api/walls/\(id(wallId))/docs"
    }

    static func document(_ wallId: UUID, kind: DataDocumentKind, sha: String) -> String {
        "/api/walls/\(id(wallId))/d/\(kind.rawValue)/\(sha)"
    }

    /// The wall's running background jobs and those that ended in the last hour (wall admins only).
    static func progress(_ wallId: UUID) -> String {
        "/api/v1/walls/\(id(wallId))/progress"
    }

    static func mine(_ wallId: UUID) -> String {
        "/api/v1/me/walls/\(id(wallId))/mine"
    }

    static func asset(_ wallId: UUID, sha: String, width: Int) -> String {
        "/api/walls/\(id(wallId))/a/\(sha)/\(width)"
    }

    /// A hold product's picture: public catalogue data, shared by every wall.
    static func holdProductImage(_ productId: UUID) -> String {
        "/api/hold-products/\(id(productId))/image"
    }

    /// The picture a wall shows of its own.
    static func holdProductImage(_ productId: UUID, wallId: UUID, version: String) -> String {
        "\(holdProductImage(productId))?wall=\(id(wallId))&v=\(version)"
    }

    static func wallHoldProduct(_ productId: UUID, wallId: UUID) -> String {
        "/api/v1/walls/\(id(wallId))/hold-products/\(id(productId))"
    }

    /// Whether `sha` is 64 lowercase hex digits, the one form a hashed URL takes.
    static func isSha(_ sha: String?) -> Bool {
        guard let sha, sha.count == 64 else {
            return false
        }
        return sha.allSatisfy { ("0"..."9").contains($0) || ("a"..."f").contains($0) }
    }

    /// Lowercase, as the server writes ids.
    static func id(_ uuid: UUID) -> String {
        uuid.uuidString.lowercased()
    }
}
