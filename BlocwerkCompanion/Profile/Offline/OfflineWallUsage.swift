import Foundation

/// One wall saved on this iPhone: what it takes and whether it opens offline.
struct OfflineWallUsage: Equatable, Identifiable {
    let id: UUID
    var name: String
    /// Its documents and photos, in bytes.
    var bytes: Int64
    var documentCount: Int
    var photoCount: Int
    /// The wall document and its index are saved, so the wall opens with no connection.
    var isReady: Bool
    /// The files only this wall uses, which removing it frees.
    var ownFiles: Set<String>
}
