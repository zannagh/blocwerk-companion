/// What to do when filming adds nothing new: one move towards the nearest weak surface.
struct StallAdvice: Equatable, Hashable, Sendable {
    enum Move: Equatable, Hashable, Sendable {
        case step(HintDirection)
        case point(HintDirection)
        case closer
        case further
        case below
        case toTheSide
    }

    var move: Move
    /// The surface in words: "the left side wall", "the recess".
    var surface: String

    var text: String {
        "Nothing new from here: " + action
    }

    private var action: String {
        switch move {
        case .step(let direction): "step \(direction.label.lowercased()) to \(surface)"
        case .point(let direction): "point \(direction.label.lowercased()) at \(surface)"
        case .closer: "step closer to \(surface)"
        case .further: "step back from \(surface)"
        case .below: "film \(surface) from below"
        case .toTheSide: "step to the side, keep \(surface) in view"
        }
    }

    var systemImage: String {
        switch move {
        case .step(let direction), .point(let direction): direction.systemImage
        case .closer: "arrow.up.forward"
        case .further: "arrow.down.backward"
        case .below: "arrow.up"
        case .toTheSide: "arrow.left.and.right"
        }
    }
}
