import Foundation

/// The card's wording of sizes and a wall's contents.
enum OfflineStorageText {
    static func bytes(_ count: Int64) -> String {
        ByteCountFormatter.string(fromByteCount: count, countStyle: .file)
    }

    /// "12 documents · 8 photos".
    static func breakdown(_ wall: OfflineWallUsage) -> String {
        let documents = wall.documentCount == 1 ? "1 document" : "\(wall.documentCount) documents"
        let photos = wall.photoCount == 1 ? "1 photo" : "\(wall.photoCount) photos"
        return "\(documents) · \(photos)"
    }
}
