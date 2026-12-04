import Foundation
@testable import Blocwerk

/// Answers fixed distances.
struct FixedPanelMatcher: PanelImageMatching {
    var found: [PanelCell: Double] = [:]
    /// How long it takes to answer.
    var delay = Duration.zero
    var error: PanelMatchError?

    func distances(from photo: URL, to references: [PanelCell: Data]) async throws -> [PanelCell: Double] {
        try? await Task.sleep(for: delay)
        if let error {
            throw error
        }
        return found
    }
}
