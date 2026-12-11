import Foundation

/// Holds a task started inside a callback, to wait for it afterwards.
final class FakeTaskBox: @unchecked Sendable {
    var task: Task<Void, any Error>?
}
