import CoreGraphics
import Foundation

/// What the missing hold's photo draws, as the page hands it over.
struct LookOverStageState: Equatable {
    /// Whose hold is asked about: another one moves the photo to its place.
    var findingId: UUID
    /// The holds the update found, or that a person placed.
    var holds: [LookOverPanelHold] = []
    /// Where the hold was, dashed.
    var old: LookOverPanelHold?
    /// The hold that was tapped, or the missing one at the tapped spot.
    var marked: LookOverPanelHold?
    /// The box around where it was, in shares of the photo: what the photo opens on.
    var focus: CGRect
    /// What the question's card covers at the bottom.
    var obscuredBottom: CGFloat = 0
}
