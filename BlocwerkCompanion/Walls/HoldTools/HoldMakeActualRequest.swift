import Foundation

/// The body of making a virtual hold real: `{}`, or the hold found on the photo whose place and look it takes.
struct HoldMakeActualRequest: Encodable, Equatable, Sendable {
    let detectedHoldId: String?

    init(detected: UUID?) {
        detectedHoldId = detected.map(WallPaths.id)
    }
}
