import Foundation

/// The completion handler the system hands over with a background session's events: called once, on the main thread.
final class SystemCompletion: @unchecked Sendable {
    private let handler: () -> Void

    init(_ handler: @escaping () -> Void) {
        self.handler = handler
    }

    func call() {
        handler()
    }
}
