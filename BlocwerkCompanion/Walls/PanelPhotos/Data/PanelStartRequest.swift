import Foundation

/// Body of `POST …/refresh/{run}/start`.
struct PanelStartRequest: Codable, Hashable, Sendable {
    let choices: [PanelChoice]
    /// Photos only: the wall's 3D model stays as it is.
    var keepModel = true
}
