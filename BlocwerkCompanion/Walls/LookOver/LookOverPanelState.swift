import UIKit

/// The photo of a panel on the missing hold's page.
enum LookOverPanelState: Equatable {
    case loading
    case shown(UIImage)
    case noPhoto
    /// The instance is older than the route for a photo's holds.
    case unsupported
    case failed(String)
}
