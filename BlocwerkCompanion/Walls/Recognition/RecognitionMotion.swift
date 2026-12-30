import Foundation

/// How far a hold is shown: nothing, its box, its outline, its pull direction.
enum RecognitionLevel: Int, Comparable, Sendable {
    case hidden, box, outline, pull

    static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    /// Seconds the step towards this level takes, when nothing has to hurry.
    var length: Double {
        switch self {
        case .hidden: 0
        case .box: 0.43
        case .outline: 0.62
        case .pull: 0.46
        }
    }
}

/// The moves still to be played, hold by hold. The show never falls far behind what arrived: what is left is squeezed
/// towards now, and what is moving keeps its place.
struct RecognitionMotion: Equatable, Sendable {
    struct Step: Equatable, Sendable {
        let level: RecognitionLevel
        var start: Double
        var length: Double

        var end: Double { start + length }

        func share(at now: Double) -> Double {
            length > 0 ? min(max((now - start) / length, 0), 1) : 1
        }
    }

    /// The steps that are left, by hold, the next one first.
    private(set) var steps: [Int: [Step]] = [:]
    /// What each hold shows once nothing moves it.
    private(set) var reached: [Int: RecognitionLevel] = [:]
    private var slot = 0.0

    static let stagger = 0.034
    static let lag = 1.1
    static let lagAtEnd = 0.8

    var isStill: Bool { steps.isEmpty }

    func level(of id: Int) -> RecognitionLevel {
        reached[id] ?? .hidden
    }

    /// The last level a hold is on its way to, or has reached.
    func planned(_ id: Int) -> RecognitionLevel {
        steps[id]?.last?.level ?? level(of: id)
    }

    /// Whether the hold is seen at this level: one that is half way there counts.
    func shows(_ id: Int, _ wanted: RecognitionLevel, at now: Double) -> Bool {
        if level(of: id) >= wanted {
            return true
        }
        guard let step = steps[id]?.first else {
            return false
        }
        return step.level >= wanted && step.share(at: now) > 0.5
    }

    mutating func plan(_ id: Int, _ level: RecognitionLevel, now: Double) {
        slot = max(now, slot + Self.stagger)
        let start = max(slot, steps[id]?.last?.end ?? 0)
        steps[id, default: []].append(Step(level: level, start: start, length: level.length))
    }

    /// Shown without playing: coming back, and where motion is reduced.
    mutating func set(_ id: Int, _ level: RecognitionLevel) {
        steps[id] = nil
        reached[id] = max(level, self.level(of: id))
    }

    mutating func hurry(now: Double, within limit: Double) {
        let end = steps.values.compactMap { $0.last?.end }.max() ?? now
        guard end - now > limit else {
            return
        }
        let factor = limit / (end - now)
        steps = steps.mapValues { list in
            list.map { step in
                // A step under way keeps what it has shown: only what is left of it gets shorter.
                let share = step.start < now ? step.share(at: now) : 0
                let left = max(step.end - max(step.start, now), 0) * factor
                let length = share < 1 ? left / (1 - share) : 0
                let start = step.start < now ? now - share * length : now + (step.start - now) * factor
                return Step(level: step.level, start: start, length: length)
            }
        }
        slot = max(now, now + (slot - now) * factor)
    }

    /// Takes the steps that are over; true when a hold reached a new level.
    @discardableResult
    mutating func advance(to now: Double) -> Bool {
        var changed = false
        for (id, list) in steps {
            let done = list.prefix { $0.end <= now }
            guard let last = done.last else {
                continue
            }
            reached[id] = max(last.level, level(of: id))
            steps[id] = done.count == list.count ? nil : Array(list.dropFirst(done.count))
            changed = true
        }
        return changed
    }
}
