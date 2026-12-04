import Foundation

/// Whether the photos kept for a wall are the reader's.
enum PanelPhotoAccess: Hashable, Sendable {
    case mine
    case someoneElses
    /// Not known until the instance says who is signed in: nothing is shown, sent or deleted.
    case unknown
    /// The list of photos cannot be read: they are left alone until the reader deletes them.
    case unreadable
}
