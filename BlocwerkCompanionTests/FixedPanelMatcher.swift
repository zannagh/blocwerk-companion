import Foundation
@testable import Blocwerk

/// Answers fixed distances.
struct FixedPanelMatcher: PanelImageMatching {
    var found: [PanelCell: Double] = [:]

    func distances(from photo: URL, to references: [PanelCell: Data]) async -> [PanelCell: Double] {
        found
    }
}
