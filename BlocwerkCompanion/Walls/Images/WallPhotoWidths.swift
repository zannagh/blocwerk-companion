import Foundation

/// The renditions to try, in order, as the offline client's `PhotoUrls` orders them: the one for the screen, the
/// thumbnail every client caches, then the capped one. Never the uncapped original.
enum WallPhotoWidths {
    /// A wall card's thumbnail.
    static let card = [640]
    /// A panel at phone width (402 pt at 3x is about 1280 pixels).
    static let panel = [1280, 640, 1920]
    /// A zoomed-in panel.
    static let zoomed = [1920, 1280]
}
