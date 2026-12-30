import CoreGraphics
import Foundation

/// What a recognition has found and how far it is shown. Time is handed in, in seconds, so that it can be tested.
struct RecognitionShow: Equatable, Sendable {
    private(set) var holds: [RecognitionHold] = []
    private(set) var motion = RecognitionMotion()
    /// The parts of the photo searched so far, the one being searched last.
    private(set) var searched: [CGRect] = []
    /// Set once the search is over.
    private(set) var total: Int?
    private(set) var hasPulls = true
    private(set) var isFinished = false
    private(set) var isLost = false
    private(set) var hasFailed = false
    private(set) var isUnavailable = false
    private var index: [Int: Int] = [:]

    /// Reduce Motion: nothing moves, and each of the three parts shows at once when it is complete.
    var isStill = false

    subscript(id: Int) -> RecognitionHold? {
        index[id].map { holds[$0] }
    }

    /// `atOnce` for what arrived while the page was away: taken over without playing it.
    mutating func take(_ piece: RecognitionPiece, now: Double, atOnce: Bool = false) {
        switch piece {
        case .searching(let area):
            searched.append(area)
        case .boxes(let found):
            for box in found where index[box.id] == nil {
                index[box.id] = holds.count
                holds.append(RecognitionHold(id: box.id, box: box.box))
                show(box.id, .box, now: now, atOnce: atOnce)
            }
        case .found(let count):
            total = count
        case .outlines(let outlines):
            for outline in outlines {
                change(outline.id) { ($0.outline, $0.color) = (outline.points, outline.color) }
                show(outline.id, .outline, now: now, atOnce: atOnce)
            }
        case .pulls(let guesses):
            for guess in guesses {
                change(guess.id) { $0.pull = guess.direction }
                show(guess.id, .pull, now: now, atOnce: atOnce)
            }
        case .connection(let lost):
            isLost = lost
        case .finished(let withPulls):
            (isFinished, hasPulls, isLost) = (true, withPulls, false)
        case .restart:
            let still = isStill
            self = RecognitionShow()
            isStill = still
        case .failed:
            (isFinished, hasFailed, isLost) = (true, true, false)
        case .unavailable:
            isUnavailable = true
        }
        if !atOnce {
            motion.hurry(now: now, within: isFinished ? RecognitionMotion.lagAtEnd : RecognitionMotion.lag)
        }
        if isStill {
            showCompleteParts()
        }
    }

    @discardableResult
    mutating func advance(to now: Double) -> Bool {
        motion.advance(to: now)
    }

    /// How many holds show at least this much.
    func count(showing level: RecognitionLevel) -> Int {
        holds.reduce(0) { $0 + (motion.level(of: $1.id) >= level ? 1 : 0) }
    }

    /// The frame runs over the photo: nothing found yet to count.
    var isSearching: Bool {
        !searched.isEmpty && total == nil && !isFinished && !isLost && !isUnavailable && !isStill
    }

    /// Nothing is left to play and nothing more comes.
    var isSettled: Bool {
        isFinished && motion.isStill
    }

    private mutating func change(_ id: Int, _ edit: (inout RecognitionHold) -> Void) {
        if let place = index[id] {
            edit(&holds[place])
        }
    }

    private mutating func show(_ id: Int, _ level: RecognitionLevel, now: Double, atOnce: Bool) {
        guard index[id] != nil, !isStill else {
            return
        }
        if atOnce {
            motion.set(id, level)
        } else {
            motion.plan(id, level, now: now)
        }
    }

    private mutating func showCompleteParts() {
        guard let total, total > 0 else {
            return
        }
        let outlined = holds.count { $0.outline != nil }
        let pulled = holds.count { $0.pull != nil }
        let level: RecognitionLevel = isFinished && hasPulls && pulled > 0 ? .pull
            : outlined >= total || isFinished && outlined > 0 ? .outline : .box
        for hold in holds {
            motion.set(hold.id, level)
        }
    }
}
