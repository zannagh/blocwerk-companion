import CoreGraphics
import Foundation
import Observation

/// Pieces that arrived together. A backlog is what was found while nobody looked: it is taken over at once.
struct RecognitionBatch: Equatable, Sendable {
    var pieces: [RecognitionPiece]
    var isBacklog = false
}

/// One place's live view of a recognition: takes the pieces, keeps the clock while something moves, and keeps what the
/// drawing needs. The same for a new wall and for Wall Training.
@MainActor
@Observable
final class RecognitionLiveModel {
    private(set) var show = RecognitionShow()
    /// Seconds since the view began; moves only while something is drawn moving.
    private(set) var now = 0.0
    /// When the part being searched was told.
    private(set) var searchedSince = 0.0
    private(set) var words: RecognitionWords
    /// The line VoiceOver is to hear next.
    private(set) var announcement: String?
    /// What the lower layer draws: brought up a few times a second, so that a frame only pays for what moves.
    private(set) var kept = RecognitionKept()
    var tapped: Int?
    /// The instance has answered about a running recognition.
    private(set) var isWatching = false

    @ObservationIgnored private var size = CGSize.zero
    @ObservationIgnored private var zoomStep = 1.0
    @ObservationIgnored private var keptAt = -1.0
    @ObservationIgnored private var isDirty = false
    @ObservationIgnored private var ticker: Task<Void, Never>?
    private let clock: @MainActor () -> Double
    private let start: Double

    static let keepEvery = 0.25
    static let frame = Duration.milliseconds(33)
    /// Seconds the line takes through the searched part, again and again while it is searched.
    static let sweep = 1.2

    init(isStill: Bool = false, clock: @escaping @MainActor () -> Double = { Date.now.timeIntervalSinceReferenceDate }) {
        self.clock = clock
        start = clock()
        var show = RecognitionShow()
        show.isStill = isStill
        self.show = show
        words = RecognitionWords(show)
    }

    /// Reads the feed to its end, or until the view goes away.
    func run(_ feed: AsyncStream<RecognitionBatch>) async {
        for await batch in feed {
            take(batch)
            tick()
        }
        // The view went away: the clock stops with the feed.
        if Task.isCancelled {
            ticker?.cancel()
        }
    }

    func take(_ batch: RecognitionBatch) {
        now = clock() - start
        isWatching = !batch.pieces.contains(.unavailable)
        for piece in batch.pieces {
            show.take(piece, now: now, atOnce: batch.isBacklog)
            if case .searching = piece {
                searchedSince = now
            }
            if !batch.isBacklog, let line = RecognitionWords.announcement(after: piece, show) {
                announcement = line
            }
        }
        if batch.isBacklog, let total = show.total, !show.isFinished {
            announcement = "\(total) holds found so far."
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

    /// Nothing to draw anew until something arrives: nothing moves, the line through the searched part has run its way,
    /// and the lower layer is up to date (or there is no photo on screen yet).
    var isIdle: Bool {
        show.motion.isStill && !show.isSearching && (!isDirty || size.width == 0)
    }

    func drawn(at size: CGSize, zoom: Double) {
        let step = RecognitionArrow.step(for: zoom)
        let base = CGSize(width: size.width / max(zoom, 1) * step, height: size.height / max(zoom, 1) * step)
        guard step != zoomStep || abs(base.width - self.size.width) > 0.5 else {
            return
        }
        (zoomStep, self.size, isDirty, keptAt) = (step, base, true, -1)
        refresh()
    }

    /// The hold under a point given as shares of the photo.
    func tap(at share: CGPoint) {
        let hit = show.holds.filter { RecognitionGeometry.contains($0.shape, share) }
        tapped = hit.min { $0.box.width * $0.box.height < $1.box.width * $1.box.height }?.id
    }

    private func refresh() {
        let next = RecognitionWords(show)
        if next != words {
            words = next
        }
        guard isDirty, size.width > 0, now - keptAt >= Self.keepEvery || show.motion.isStill else {
            return
        }
        kept = RecognitionKept(
            revision: kept.revision + 1, layout: RecognitionLayout(holds: show.holds, size: size),
            holds: show.holds, levels: show.motion.reached)
        (keptAt, isDirty) = (now, false)
    }

    private func tick() {
        guard ticker == nil else {
            return
        }
        ticker = Task {
            while !isIdle, !Task.isCancelled {
                step()
                try? await Task.sleep(for: Self.frame)
            }
            ticker = nil
        }
    }
}

/// The lower layer's content. Equal while its revision is: then it is not drawn again.
struct RecognitionKept: Equatable, Sendable {
    var revision = 0
    var layout = RecognitionLayout(holds: [], size: .zero)
    var holds: [RecognitionHold] = []
    var levels: [Int: RecognitionLevel] = [:]

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.revision == rhs.revision
    }
}
