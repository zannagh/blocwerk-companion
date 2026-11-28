import Foundation

/// A link ready for the share sheet.
struct SharedWallLink: Identifiable, Equatable {
    let url: URL
    var id: URL { url }
}
