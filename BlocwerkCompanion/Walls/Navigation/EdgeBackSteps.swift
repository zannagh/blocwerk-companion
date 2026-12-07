/// A page's own step back for a stack's left-edge swipe, taken before the stack pops (the boulder browser's levels,
/// as the browser's back on the web). A page sets its step while it is on screen and has a level to go up to.
@MainActor
enum EdgeBackSteps {
    static let walls = "walls"

    private static var steps: [String: () -> Void] = [:]

    static func set(_ step: (() -> Void)?, for stack: String) {
        steps[stack] = step
    }

    /// Takes the stack's page step, if it has one; false leaves the swipe to the stack.
    static func take(for stack: String) -> Bool {
        guard let step = steps[stack] else {
            return false
        }
        step()
        return true
    }
}
