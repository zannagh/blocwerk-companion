import CoreGraphics

/// A pull direction a model suggests; nobody has said it is right. `certainty` runs from 0 to 20.
struct ProposedPull: Decodable, Equatable, Sendable {
    let dx: Double
    let dy: Double
    let certainty: Double

    /// To rely on, mostly; no guess.
    var isSure: Bool {
        if case .sure = direction { true } else { false }
    }

    /// Nil when it points nowhere.
    var direction: RecognitionPull? {
        if dx == 0, dy == 0 {
            nil
        } else if certainty >= 6 {
            .sure(CGVector(dx: dx, dy: dy))
        } else if certainty >= 3 {
            .unsure(CGVector(dx: dx, dy: dy))
        } else {
            .unknown
        }
    }
}
