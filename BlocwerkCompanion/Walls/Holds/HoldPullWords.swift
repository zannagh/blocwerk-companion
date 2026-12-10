import Foundation

/// A hold's pull direction and squeeze axis in words, for VoiceOver ("pulled down", "pinch, squeezed side to side"),
/// read on a photo of `aspect` (width over height), so a direction reads as it is drawn.
enum HoldPullWords {
    /// "pulled down and left"; nil without a direction.
    static func pull(_ vector: DocumentPoint, aspect: Double) -> String? {
        guard let sector = sector(vector, aspect: aspect) else {
            return nil
        }
        let names = ["right", "down and right", "down", "down and left", "left", "up and left", "up", "up and right"]
        return "pulled \(names[sector])"
    }

    /// "pinch, squeezed side to side"; nil without an axis.
    static func squeeze(_ axis: DocumentPoint, aspect: Double) -> String? {
        guard let sector = sector(axis, aspect: aspect) else {
            return nil
        }
        switch sector % 4 {
        case 0: return "pinch, squeezed side to side"
        case 2: return "pinch, squeezed top to bottom"
        default: return "pinch, squeezed diagonally"
        }
    }

    /// One boulder hold's label: its role, then its pull and squeeze; nil when it has neither.
    static func label(_ hold: HoldsDocumentHold, role: HoldRole?, aspect: Double) -> String? {
        let marks = [hold.pull.flatMap { pull($0, aspect: aspect) }, hold.squeeze.flatMap { squeeze($0, aspect: aspect) }]
            .compactMap { $0 }
        guard !marks.isEmpty else {
            return nil
        }
        let name: String
        switch role?.kind {
        case .start: name = "Start hold"
        case .top: name = "Top hold"
        default: name = "Hold"
        }
        return ([name] + marks).joined(separator: ", ")
    }

    /// The labels of the holds that have a pull or squeeze, one sentence each, at most `limit` of them and then how many
    /// more; nil when none has.
    static func summary(_ holds: [HoldsDocumentHold], roles: [UUID: HoldRole], aspect: Double, limit: Int = 6) -> String? {
        let labels = holds.compactMap { label($0, role: roles[$0.id], aspect: aspect) }
        guard !labels.isEmpty else {
            return nil
        }
        let shown = labels.prefix(limit).joined(separator: ". ")
        let more = labels.count - min(limit, labels.count)
        return more > 0 ? "\(shown). And \(more) more" : shown
    }

    /// The eighth of the circle the vector points into on the photo (0 right, 2 down, 4 left, 6 up).
    private static func sector(_ vector: DocumentPoint, aspect: Double) -> Int? {
        let across = vector.dx * max(aspect, 0.01)
        guard (across * across + vector.dy * vector.dy).squareRoot() > 1e-6 else {
            return nil
        }
        let angle = atan2(vector.dy, across)
        let eighths = Int((angle / (.pi / 4)).rounded())
        return (eighths % 8 + 8) % 8
    }
}
