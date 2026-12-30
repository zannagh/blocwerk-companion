import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

/// The live view of a recognition: how far it is shown, and what it says.
struct RecognitionShowTests {
    @Test func theShowNeverFallsFarBehind() {
        let stream = RecognitionMadeUpStream(holds: 1200, columns: 40)
        var show = RecognitionShow()
        for piece in stream.whole {
            show.take(piece, now: 1)
        }
        #expect(!show.isSettled)
        show.advance(to: 1 + RecognitionMotion.lagAtEnd + 0.01)
        #expect(show.isSettled)
        #expect(show.count(showing: .pull) == 1200)
    }

    @Test func aStepUnderWayKeepsItsPlaceWhenItIsHurried() {
        let id = UUID()
        var motion = RecognitionMotion()
        motion.plan(id, .box, now: 0)
        motion.plan(id, .outline, now: 0)
        motion.plan(id, .pull, now: 0)
        let before = motion.steps[id]![0].share(at: 0.2)
        motion.hurry(now: 0.2, within: 0.4)
        #expect(abs(motion.steps[id]![0].share(at: 0.2) - before) < 0.001)
        #expect(motion.steps[id]!.last!.end <= 0.6 + 0.001)
    }

    @Test func comingBackShowsTheStateReached() {
        let stream = RecognitionMadeUpStream(holds: 20)
        var show = RecognitionShow()
        for piece in [stream.boxes, .found(20), stream.outlines] {
            show.take(piece, now: 0, atOnce: true)
        }
        #expect(show.motion.isStill)
        #expect(show.count(showing: .outline) == 20)
    }

    @Test func withLessMotionEachPartComesAtOnceWhenItIsComplete() {
        let stream = RecognitionMadeUpStream(holds: 2)
        var show = RecognitionShow()
        show.isStill = true
        show.take(stream.boxes, now: 0)
        #expect(show.count(showing: .box) == 0)
        show.take(.found(2), now: 0)
        #expect(show.count(showing: .box) == 2 && show.count(showing: .outline) == 0)
        show.take(stream.outlines, now: 1)
        #expect(show.count(showing: .outline) == 2 && show.count(showing: .pull) == 0)
        show.take(stream.pulls(), now: 2)
        show.take(.finished(hasPulls: true), now: 3)
        #expect(show.count(showing: .pull) == 2 && show.motion.isStill)
    }

    @Test func theCardGoesFromLookingToDone() {
        let stream = RecognitionMadeUpStream(holds: 3)
        var show = RecognitionShow()
        #expect(RecognitionWords(show).title == "Looking for holds")
        show.take(stream.boxes, now: 0, atOnce: true)
        show.take(.found(3), now: 0, atOnce: true)
        #expect(RecognitionWords(show).title == "Tracing outlines")
        show.take(stream.outlines, now: 0, atOnce: true)
        #expect(RecognitionWords(show).title == "Finding pull directions")
        show.take(.connection(isLost: true), now: 0)
        #expect(RecognitionWords(show).kind == .lost)
        show.take(stream.pulls(.unsure(CGVector(dx: 1, dy: 0))), now: 0, atOnce: true)
        show.take(.finished(hasPulls: true), now: 0, atOnce: true)
        let words = RecognitionWords(show)
        #expect(words.title == "3 holds found" && words.more == "3 arrows are a guess (dashed), 0 are missing (?).")
    }

    @Test func nothingFoundAndNoPullsAreSaid() {
        var nothing = RecognitionShow()
        nothing.take(.found(0), now: 0)
        nothing.take(.finished(hasPulls: true), now: 0)
        #expect(RecognitionWords(nothing).kind == .nothing)
        let stream = RecognitionMadeUpStream(holds: 1)
        var plain = RecognitionShow()
        for piece in [stream.boxes, .found(1), stream.outlines, .finished(hasPulls: false)] {
            plain.take(piece, now: 0, atOnce: true)
        }
        #expect(RecognitionWords(plain).bars.count == 2)
        #expect(RecognitionWords(plain).more.hasPrefix("No pull directions this time."))
    }

    @Test func voiceOverHearsFewLines() {
        let stream = RecognitionMadeUpStream(holds: 50)
        var show = RecognitionShow()
        let lines = stream.whole.compactMap { piece -> String? in
            show.take(piece, now: 0, atOnce: true)
            return RecognitionWords.announcement(after: piece, show)
        }
        #expect(lines.count == 2)
    }

    @MainActor @Test func theModelSettlesAndRests() {
        var time = 0.0
        let model = RecognitionLiveModel(clock: { time })
        model.drawn(at: CGSize(width: 390, height: 390), zoom: 1)
        model.take(RecognitionBatch(pieces: RecognitionMadeUpStream(holds: 10).whole))
        #expect(!model.isIdle)
        time = 2
        model.step()
        #expect(model.isIdle && model.words.kind == .done)
        #expect(model.kept.levels.count == 10)
    }

    @MainActor @Test func aBacklogIsTakenOverAtOnce() {
        let model = RecognitionLiveModel(clock: { 0 })
        let stream = RecognitionMadeUpStream(holds: 4)
        model.take(RecognitionBatch(pieces: [stream.boxes, .found(4), stream.outlines], isBacklog: true))
        #expect(model.show.motion.isStill && model.announcement == "4 holds found so far.")
    }
}
