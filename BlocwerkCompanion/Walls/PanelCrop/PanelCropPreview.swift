import Foundation

/// What a crop would cut off.
struct PanelCropPreview: Decodable, Equatable, Sendable {
    let removedHoldIds: [UUID]
    let keptHoldCount: Int
    let boulders: [PanelCropBoulder]
}
