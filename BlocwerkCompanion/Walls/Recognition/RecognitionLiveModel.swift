import CoreGraphics
import Foundation
import Observation

/// Pieces that arrived together. A backlog is what was found while nobody looked: it is taken over at once.
struct RecognitionBatch: Equatable, Sendable {
    var pieces: [RecognitionPiece]
    var isBacklog = false
}

/// The lower layer's content. Equal while its revision is: then it is not drawn again.
struct RecognitionKept: Equatable, Sendable {
    var revision = 0
    var picture: RecognitionPicture
    var levels: [Int: RecognitionLevel] = [:]

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.revision == rhs.revision
    }
}

/// One place's live view of a recognition: takes the pieces, keeps the clock while something moves, and keeps what the
/// drawing needs. The same for a new wall and for Wall Training.
@MainActor
@Observable
final class RecognitionLiveModel {
    /// Where the reading has got to: kept with what was drawn from it.
    let memory = RecognitionMemory()
    private(set) var show = RecognitionShow()
    /// Seconds since the view began; moves only while something is drawn moving.
    private(set) var now = 0.0
    private(set) var words: RecognitionWords
    /// The line VoiceOver is to hear next.
    private(set) var announcement: String?
    /// What the lower layer draws: brought up a few times a second, so that a frame only pays for what moves.
    private(set) var kept: RecognitionKept
    private(set) var tapped: Int?
    /// The instance has answered about a running recognition.
    private(set) var isWatching = false
    /// Where everything is at the zoom step of this moment.
    private(set) var layout = RecognitionLayout(holds: [], size: .zero)

    /// The photo's size at the zoom step, for which the layout is made or being made.
    @ObservationIgnored private var wanted = CGSize.zero
    /// A large wall's layout on its way, and the holds that changed meanwhile.
    @ObservationIgnored private var laying: Task<Void, Never>?
    @ObservationIgnored private var meanwhile: [RecognitionHold] = []
    /// How many holds that layout is of.
    @ObservationIgnored private var known = 0
    @ObservationIgnored private var keptAt = -1.0
    @ObservationIgnored private var isDirty = false
    @ObservationIgnored private var ticker: Task<Void, Never>?
    /// The reader may go on with the holds afterwards. Can turn out while the search runs.
    @ObservationIgnored var mayEdit: Bool {
        didSet { refresh() }
    }
    private let clock: @MainActor () -> Double
    private let start: Double

    static let keepEvery = 0.25
    static let frame = Duration.milliseconds(33)
    /// Seconds in which the frame closes round the photo at the end.
    static let closing = 0.62
    /// From this many holds on, a whole layout is made beside the main actor: with 1,200 it takes longer than a frame.
    static let large = 150

    init(
        isStill: Bool = false, mayEdit: Bool = false,
        clock: @escaping @MainActor () -> Double = { Date.now.timeIntervalSinceReferenceDate }
    ) {
        self.clock = clock
        self.mayEdit = mayEdit
        start = clock()
        kept = RecognitionKept(picture: RecognitionPicture(RecognitionLayout(holds: [], size: .zero)))
        var show = RecognitionShow()
        show.isStill = isStill
        self.show = show
        words = RecognitionWords(show, now: 0)
    }

    /// Reads the feed to its end, or until the view goes away.
    func run(_ feed: AsyncStream<RecognitionBatch>) async {
        // Read again after a pause: what still moves goes on, whether or not anything new arrives.
        tick()
        for await batch in feed {
            take(batch)
            tick()
        }
        // The view went away: the clock stops with the feed.
        if Task.isCancelled {
            stopTicking()
        }
    }

    func take(_ batch: RecognitionBatch) {
        now = clock() - start
        if batch.pieces.contains(.unavailable) {
            forget()
            return
        }
        isWatching = true
        for piece in batch.pieces {
            show.take(piece, now: now, atOnce: batch.isBacklog)
            if case .holds(let changed) = piece {
                place(changed)
            }
            if !batch.isBacklog, mayEdit || !piece.isDirecting, let line = RecognitionWords.announcement(after: piece, show) {
                announcement = line
            }
        }
        if batch.isBacklog, let total = show.total, !show.isFinished {
            announcement = "\(RecognitionWords.holds(total)) found so far."
        }
        isDirty = true
        refresh()
    }

    /// One frame: what is over is taken, the words and the lower layer follow.
    func step() {
        now = clock() - start
        if show.advance(to: now) {
            isDirty = true
        }
        refresh()
    }

    /// Nothing to draw anew until something arrives: nothing moves, neither the search nor the end is being shown, and
    /// the lower layer is up to date (or there is no photo on screen yet).
    var isIdle: Bool {
        let isSearching = !show.isStill && !show.isFinished && !RecognitionSearch.isOver(foundAt: show.foundAt, now: now)
        let isClosing = !show.isStill && show.endedAt.map { now - $0 < Self.closing } ?? show.isFinished
        return show.motion.isStill && !isSearching && !isClosing && (!isDirty || layout.size.width == 0)
    }

    func drawn(at size: CGSize, zoom: Double) {
        let step = RecognitionArrow.step(for: zoom)
        let base = CGSize(width: size.width / max(zoom, 1) * step, height: size.height / max(zoom, 1) * step)
        guard abs(base.width - wanted.width) > 0.5 else {
            return
        }
        wanted = base
        layOut()
    }

    /// The hold under a point given as shares of the photo; a tap beside every hold takes the choice back.
    func tap(at share: CGPoint) {
        let point = RecognitionGeometry.point(share, in: layout.size)
        let hit = layout.outlines.filter { $0.value.bounds.contains(point) && RecognitionGeometry.contains($0.value.points, point) }
        tapped = hit.min { $0.value.bounds.width * $0.value.bounds.height < $1.value.bounds.width * $1.value.bounds.height }?.key
    }

    private func forget() {
        // Nothing is watched: nothing moves.
        stopTicking()
        let isStill = show.isStill
        show = RecognitionShow()
        show.isStill = isStill
        (isWatching, announcement, tapped, isDirty) = (false, nil, nil, true)
        layOut()
    }

    /// New holds change the measures, which hold for all; a changed one only its own place and its neighbours'. Many at
    /// once, as after a lost line, are laid out like a new wall.
    private func place(_ changed: [RecognitionHold]) {
        if show.holds.count != known || changed.count >= Self.large {
            layOut()
        } else if laying == nil {
            layout.update(changed)
        } else {
            meanwhile += changed
        }
    }

    /// The whole layout anew. What was laid out before is drawn, scaled, until a large one is ready.
    private func layOut() {
        laying?.cancel()
        (laying, meanwhile, known) = (nil, [], show.holds.count)
        let (holds, size) = (show.holds, wanted)
        guard holds.count >= Self.large, size.width > 0 else {
            use(RecognitionLayout(holds: holds, size: size))
            return
        }
        laying = Task {
            let next = await Task.detached(priority: .userInitiated) { RecognitionLayout(holds: holds, size: size) }.value
            guard !Task.isCancelled else {
                return
            }
            laying = nil
            use(next)
        }
    }

    private func use(_ next: RecognitionLayout) {
        layout = next
        layout.update(meanwhile)
        (meanwhile, isDirty, keptAt) = ([], true, -1)
        refresh()
    }

    private func refresh() {
        let next = RecognitionWords(show, now: now, mayEdit: mayEdit, marks: layout.marks)
        if next != words {
            words = next
        }
        guard isDirty, layout.size.width > 0, now - keptAt >= Self.keepEvery || show.motion.isStill else {
            return
        }
        kept = RecognitionKept(
            revision: kept.revision + 1, picture: RecognitionPicture(layout, holds: show.holds, levels: show.motion.reached),
            levels: show.motion.reached)
        (keptAt, isDirty) = (now, false)
    }

    private func stopTicking() {
        ticker?.cancel()
        ticker = nil
    }

    private func tick() {
        guard isWatching, ticker == nil else {
            return
        }
        ticker = Task {
            while !isIdle, !Task.isCancelled {
                step()
                try? await Task.sleep(for: Self.frame)
            }
            // A stopped clock is no longer the model's: another one may run by now.
            if !Task.isCancelled {
                ticker = nil
            }
        }
    }
}
