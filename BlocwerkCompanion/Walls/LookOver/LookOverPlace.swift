import Foundation

/// What was pointed at on the photo: a hold that the missing one is, or a spot of bare wall where it is now.
enum LookOverPlace: Equatable, Sendable {
    case hold(UUID)
    case spot(panelId: UUID, x: Double, y: Double)

    var answer: LookOverAnswerKind {
        holdId == nil ? .moved : .reassign
    }

    var holdId: UUID? {
        if case .hold(let id) = self { id } else { nil }
    }

    var spot: LookOverSpotBody? {
        if case .spot(let panelId, let x, let y) = self { LookOverSpotBody(panelId: panelId, x: x, y: y) } else { nil }
    }
}
