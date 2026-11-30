import Foundation

/// How the found wall area grows over time: for the pulse on the screen ("still mapping") and
/// for telling when the far pass has found the whole outline.
struct MappingActivity: Equatable, Sendable {
    /// Growth smaller than this, in m², is noise from the mesh being rebuilt.
    static let noticeableGrowth: Float = 0.02
    /// The pulse shows this long after the last growth, in seconds.
    static let pulseSeconds: TimeInterval = 2
    /// Samples older than this are dropped, in seconds.
    static let keptSeconds: TimeInterval = 30

    private struct Sample: Equatable, Sendable {
        var time: TimeInterval
        var area: Float
    }

    private var samples: [Sample] = []
    private var lastGrowth: TimeInterval?
    private(set) var area: Float = 0

    mutating func note(area: Float, at time: TimeInterval) {
        if area > self.area + Self.noticeableGrowth {
            lastGrowth = time
        }
        if area > self.area + Self.noticeableGrowth || area < self.area {
            self.area = area
        }
        if let last = samples.last, time - last.time < 1 {
            return
        }
        samples.append(Sample(time: time, area: area))
        samples.removeAll { time - $0.time > Self.keptSeconds }
    }

    func isMapping(at time: TimeInterval) -> Bool {
        lastGrowth.map { time - $0 < Self.pulseSeconds } ?? false
    }

    /// The share the area grew by over the last `seconds`; nil until that much has been seen.
    func growth(over seconds: TimeInterval, at time: TimeInterval) -> Float? {
        guard let old = samples.last(where: { time - $0.time >= seconds }), old.area > 0 else {
            return nil
        }
        return (area - old.area) / old.area
    }
}
