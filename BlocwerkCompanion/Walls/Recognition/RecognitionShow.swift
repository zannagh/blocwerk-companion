import CoreGraphics
import Foundation

/// What a recognition has found and how far it is shown. Time is handed in, in seconds, so that it can be tested.
struct RecognitionShow: Equatable, Sendable {
    private(set) var holds: [RecognitionHold] = []
    private(set) var motion = RecognitionMotion()
    /// The holds found, without the volumes; set once the search is over.
    private(set) var total: Int?
    /// When the search was over, and when all of it had been shown.
    private(set) var foundAt: Double?
    private(set) var endedAt: Double?
    /// For how many holds this instance suggests a pull direction.
    private(set) var directions = 0
    /// The search ended for whoever watches, and the instance still looks for the directions that are missing.
    private(set) var goesOn = false
    private(set) var isSaving = false
    private(set) var isFinished = false
    private(set) var isLost = false
    private(set) var hasFailed = false
    private var index: [Int: Int] = [:]
    /// What the instance says about that; an older one says nothing.
    private var saysItGoesOn: Bool?
    /// When the pull directions were asked for; long ago when nobody looked.
    private var directingSince: Double?
    /// An instance that says nothing lets a watcher go after 30 seconds at the earliest, and goes on without them. An end
    /// before that is the end of the work. A little less than 30, as it is asked once a second.
    static let patience = 28.0

    /// Reduce Motion: nothing moves, and each of the three parts shows at once when it is complete.
    var isStill = false

    subscript(id: Int) -> RecognitionHold? {
        index[id].map { holds[$0] }
    }

    /// `atOnce` for what arrived while the page was away: taken over without playing it.
    mutating func take(_ piece: RecognitionPiece, now: Double, atOnce: Bool = false) {
        switch piece {
        case .searching, .unavailable:
            break
        case .found(let count):
            total = count
            foundAt = foundAt ?? (atOnce ? -.infinity : now)
        case .holds(let next):
            take(next, now: now, atOnce: atOnce)
        case .saving:
            isSaving = true
        case .directing(let count):
            directions = count
            directingSince = directingSince ?? (atOnce ? -.infinity : now)
        case .goesOn(let says):
            saysItGoesOn = says
        case .connection(let lost):
            isLost = lost
        case .finished:
            (isFinished, isLost) = (true, false)
            goesOn = saysItGoesOn ?? directingSince.map { now - $0 >= Self.patience } ?? false
            // What was never traced stays the circle it is stored as.
            holds.forEach { show($0.id, .outline, now: now, atOnce: atOnce) }
        case .restart:
            let still = isStill
            self = RecognitionShow()
            isStill = still
        case .failed:
            (isFinished, hasFailed, isLost) = (true, true, false)
        }
        if isStill {
            showCompleteParts()
        } else if !atOnce {
            motion.hurry(now: now, within: isFinished ? RecognitionMotion.lagAtEnd : RecognitionMotion.lag)
        }
        advance(to: now)
    }

    @discardableResult
    mutating func advance(to now: Double) -> Bool {
        let changed = motion.advance(to: now)
        if isFinished, endedAt == nil, motion.isStill {
            endedAt = now
        }
        return changed
    }

    /// How many holds show at least this much; volumes are not counted, as in `total`.
    func count(showing level: RecognitionLevel, at now: Double) -> Int {
        holds.reduce(0) { $0 + (!$1.isVolume && motion.shows($1.id, level, at: now) ? 1 : 0) }
    }

    /// The holds whose pull direction was asked for and has not come.
    var missing: Int {
        max(directions - holds.count { $0.pull != nil }, 0)
    }

    /// Nothing is left to play and nothing more comes.
    var isSettled: Bool {
        endedAt != nil
    }

    /// From the top left to the bottom right, so that what arrives together runs over the photo.
    private mutating func take(_ next: [RecognitionHold], now: Double, atOnce: Bool) {
        let ordered = next.sorted { $0.box.midX + $0.box.midY < $1.box.midX + $1.box.midY }
        for hold in ordered {
            if let place = index[hold.id] {
                holds[place] = hold
            } else {
                index[hold.id] = holds.count
                holds.append(hold)
            }
            show(hold.id, .box, now: now, atOnce: atOnce)
        }
        for hold in ordered where hold.isTraced {
            show(hold.id, .outline, now: now, atOnce: atOnce)
        }
        for hold in ordered where hold.pull != nil {
            show(hold.id, .pull, now: now, atOnce: atOnce)
        }
    }

    private mutating func show(_ id: Int, _ level: RecognitionLevel, now: Double, atOnce: Bool) {
        guard !isStill, motion.planned(id) < level else {
            return
        }
        if atOnce {
            motion.set(id, level)
        } else {
            motion.plan(id, level, now: now)
        }
    }

    private mutating func showCompleteParts() {
        guard total != nil, !holds.isEmpty else {
            return
        }
        let isTraced = isFinished || holds.allSatisfy(\.isTraced)
        let level: RecognitionLevel = isFinished ? .pull : isTraced ? .outline : .box
        for hold in holds {
            motion.set(hold.id, hold.pull == nil ? min(level, .outline) : level)
        }
    }
}
