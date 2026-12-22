import Foundation

/// The writer of a queue nobody is signed in to: nothing goes out, everything stays.
struct SignedOutMarkWriter: MarkWriter {
    func send(_ mark: QueuedMark) async -> MarkOutcome {
        .signedOut
    }
}
