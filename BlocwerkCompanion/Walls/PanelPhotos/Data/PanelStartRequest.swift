import Foundation

/// Body of `POST …/refresh/{run}/start`.
struct PanelStartRequest: Codable, Hashable, Sendable {
    let choices: [PanelChoice]
    /// Photos only: the wall's 3D model stays as it is.
    var keepModel = true
    /// The wall was fully reset: nothing is matched or carried over, and applying the update archives every boulder.
    var fullRevision = false
}
