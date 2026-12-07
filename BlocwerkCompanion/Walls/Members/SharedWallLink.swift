import Foundation

/// A link ready for the share sheet, with what the sharer should know about it (a visitor link's expiry).
struct SharedWallLink: Identifiable, Equatable {
    let url: URL
    var note: String?
    var id: URL { url }
}
