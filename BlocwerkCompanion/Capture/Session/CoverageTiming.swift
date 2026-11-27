import Foundation

/// How often frames and the mesh go to the coverage helper.
struct CoverageTiming: Sendable {
    var frameInterval: TimeInterval = 0.2
    var meshInterval: TimeInterval = 2

    private var lastFrame: TimeInterval?
    private var lastMesh: TimeInterval?

    mutating func frameDue(at time: TimeInterval) -> Bool {
        Self.due(&lastFrame, interval: frameInterval, at: time)
    }

    mutating func meshDue(at time: TimeInterval) -> Bool {
        Self.due(&lastMesh, interval: meshInterval, at: time)
    }

    private static func due(_ last: inout TimeInterval?, interval: TimeInterval, at time: TimeInterval) -> Bool {
        if let previous = last, time - previous < interval, time >= previous {
            return false
        }
        last = time
        return true
    }
}
