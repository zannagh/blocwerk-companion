import UIKit

/// The wall photo the create page sends, and a small preview decoded once for the page to show.
struct WallCreatePhoto: Sendable {
    let jpeg: Data
    let preview: UIImage?
}
