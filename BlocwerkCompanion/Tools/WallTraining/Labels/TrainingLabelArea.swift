import Foundation

/// An area of a training photo: a volume, a part to leave out of training, or a part whose holds were all checked.
struct TrainingLabelArea: Codable, Hashable, Identifiable, Sendable {
    let id: UUID
    var kind: TrainingAreaKind
    /// For an ignore area: why.
    var reason: TrainingIgnoreReason?
    var points: [TrainingAreaPoint]
    /// A checked area a later hold edit fell into: it counts again once checked anew.
    var needsCheck: Bool

    /// A box from two corners, in photo fractions.
    static func box(_ kind: TrainingAreaKind, reason: TrainingIgnoreReason?, from a: TrainingAreaPoint, to b: TrainingAreaPoint) -> TrainingLabelArea {
        let (left, right) = (min(a.x, b.x), max(a.x, b.x))
        let (top, bottom) = (min(a.y, b.y), max(a.y, b.y))
        return TrainingLabelArea(
            id: UUID(), kind: kind, reason: kind == .ignore ? reason ?? .other : nil,
            points: [.init(x: left, y: top), .init(x: right, y: top), .init(x: right, y: bottom), .init(x: left, y: bottom)],
            needsCheck: false)
    }

    /// "Ignore: a person", as the web lists areas.
    var title: String {
        reason.map { "\(kind.title): \($0.title)" } ?? kind.title
    }
}
