import Foundation

/// Lets one tap on a × through at a time. A deleted row goes at once and the next one stands under the finger, so the
/// second tap of a double tap would delete that log too: after a delete, and whenever the rows moved, taps are
/// dropped until the list has stood still for a moment.
@MainActor
final class DeleteTaps {
    static let pause: TimeInterval = 0.6

    private let now: () -> Date
    private var closedUntil = Date.distantPast

    init(now: @escaping () -> Date = { .now }) {
        self.now = now
    }

    func take(_ delete: () -> Void) {
        guard now() >= closedUntil else {
            return
        }
        listMoved()
        delete()
    }

    func listMoved() {
        closedUntil = now().addingTimeInterval(Self.pause)
    }
}
