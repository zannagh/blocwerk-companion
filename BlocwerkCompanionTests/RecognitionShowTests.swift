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
        #expect(show.count(showing: .pull, at: 5) == 1200)
    }

    @Test func aStepUnderWayKeepsItsPlaceWhenItIsHurried() {
        let id = 1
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
        for piece in [.found(20), stream.boxes, stream.outlines] {
            show.take(piece, now: 0, atOnce: true)
        }
        #expect(show.motion.isStill)
        #expect(show.count(showing: .outline, at: 0) == 20)
    }

    @Test func withLessMotionEachPartComesAtOnceWhenItIsComplete() {
        let stream = RecognitionMadeUpStream(holds: 2)
        var show = RecognitionShow()
        show.isStill = true
        show.take(stream.boxes, now: 0)
        #expect(show.count(showing: .box, at: 0) == 0)
        show.take(.found(2), now: 0)
        #expect(show.count(showing: .box, at: 0) == 2 && show.count(showing: .outline, at: 0) == 0)
        show.take(stream.outlines, now: 1)
        #expect(show.count(showing: .outline, at: 1) == 2 && show.count(showing: .pull, at: 1) == 0)
        show.take(stream.pulls(), now: 2)
        #expect(show.count(showing: .pull, at: 2) == 0)
        show.take(.finished, now: 3)
        #expect(show.count(showing: .pull, at: 3) == 2 && show.motion.isStill && show.isSettled)
    }

    @Test func theCardGoesFromLookingToDone() {
        let stream = RecognitionMadeUpStream(holds: 3)
        var show = RecognitionShow()
        #expect(RecognitionWords(show, now: 0).title == "Looking for holds")
        show.take(.found(3), now: 0, atOnce: true)
        show.take(stream.boxes, now: 0, atOnce: true)
        #expect(RecognitionWords(show, now: 0).title == "Tracing outlines")
        show.take(stream.outlines, now: 0, atOnce: true)
        // Nobody knows yet whether pull directions will come.
        #expect(RecognitionWords(show, now: 0).title == "Tracing outlines")
        show.take(.saving, now: 0, atOnce: true)
        #expect(RecognitionWords(show, now: 0).title == "Saving the holds" && RecognitionWords(show, now: 0).bars.count == 2)
        show.take(.directing(2), now: 0, atOnce: true)
        show.take(RecognitionMadeUpStream(holds: 1).pulls(), now: 0, atOnce: true)
        #expect(RecognitionWords(show, now: 0, mayEdit: true).title == "Finding pull directions")
        // Footholds and volumes are never asked about.
        #expect(RecognitionWords(show, now: 0, mayEdit: true).count == .init(number: 1, of: "of 2")
            && RecognitionWords(show, now: 0, mayEdit: true).bars == [1, 1, 0.5])
        show.take(.connection(isLost: true), now: 0)
        #expect(RecognitionWords(show, now: 0, mayEdit: true).kind == .lost)
        show.take(stream.pulls(.unsure(CGVector(dx: 1, dy: 0))), now: 0, atOnce: true)
        show.take(.finished, now: 0, atOnce: true)
        let words = RecognitionWords(show, now: 0, mayEdit: true)
        #expect(words.title == "3 holds found" && words.more == RecognitionWords.keep)
    }

    @Test func nothingFoundAndNoPullsAreSaid() {
        var nothing = RecognitionShow()
        nothing.take(.found(0), now: 0)
        nothing.take(.finished, now: 0)
        #expect(RecognitionWords(nothing, now: 0).kind == .nothing)
        let stream = RecognitionMadeUpStream(holds: 1)
        var plain = RecognitionShow()
        for piece in [.found(1), stream.boxes, stream.outlines, .finished] {
            plain.take(piece, now: 0, atOnce: true)
        }
        #expect(RecognitionWords(plain, now: 0).bars.count == 2 && RecognitionWords(plain, now: 0).title == "1 hold found")
        #expect(RecognitionWords(plain, now: 0).more.isEmpty)
        #expect(RecognitionWords(plain, now: 0, mayEdit: true).more == "You can add pull directions yourself.")
    }

    /// Only what is on the photo counts: one without room is not among them.
    @MainActor @Test func theEndCountsTheGuessesThatAreDrawn() {
        let way = CGVector(dx: 0, dy: 1)
        for (pulls, words) in [
            ([.sure(way), .sure(way)], ""), ([.unknown, .sure(way)], "1 pull direction could not be told (?)."),
            ([.unsure(way), .sure(way)], "1 arrow is a guess (dashed)."),
            ([.unsure(way), .unknown, .unknown], "1 arrow is a guess (dashed), 2 could not be told (?)."),
        ] as [([RecognitionPull], String)] {
            // The last one's arrow would leave the photo.
            let holds = (pulls + [.unsure(way)]).enumerated().map { place, pull in
                RecognitionHold(
                    id: place, box: CGRect(x: 0.2 * Double(place), y: place == pulls.count ? 0.9 : 0.4, width: 0.1, height: 0.1),
                    pull: pull)
            }
            let model = RecognitionLiveModel(mayEdit: true, clock: { 0 })
            model.drawn(at: CGSize(width: 400, height: 400), zoom: 1)
            model.take(RecognitionBatch(pieces: [.found(3), .holds(holds), .directing(holds.count), .finished], isBacklog: true))
            #expect(model.words.title == "3 holds found" && model.words.more == [words, RecognitionWords.keep].filter { !$0.isEmpty }.joined(separator: " "))
        }
    }

    /// The website's cases. What the instance says counts; one that says nothing lets nobody go before 30 seconds.
    @Test(arguments: [(29.5, nil, true), (3.0, nil, false), (29.5, false, false), (3.0, true, true)] as [(Double, Bool?, Bool)])
    func directionsStillWorkedOnAreNotCalledMissing(end: Double, says: Bool?, goesOn: Bool) {
        let stream = RecognitionMadeUpStream(holds: 3)
        var none = RecognitionShow()
        for piece in [.found(3), stream.boxes, stream.outlines, .directing(3)] {
            none.take(piece, now: 0)
        }
        var some = none
        some.take(RecognitionMadeUpStream(holds: 2).pulls(), now: 2)
        for piece in (says.map { [.goesOn($0)] } ?? []) + [RecognitionPiece.finished] {
            none.take(piece, now: end)
            some.take(piece, now: end)
        }
        some.advance(to: 90)
        none.advance(to: 90)
        let missing = { (holds: String) in
            goesOn
                ? "Pull directions for \(holds) are still being worked out."
                : "Pull directions are still missing for \(holds)."
        }
        #expect(RecognitionWords(none, now: 90, mayEdit: true).more == missing("3 holds") + " You can add pull directions yourself.")
        let words = RecognitionWords(some, now: 90, mayEdit: true, marks: .init(guessed: 1))
        #expect(words.more == missing("1 hold") + " 1 arrow is a guess (dashed). " + RecognitionWords.keep)
        #expect(words.bars.count == 3 && abs((words.bars[2] ?? 0) - 2.0 / 3) < 1e-9)
        #expect(RecognitionWords.announcement(after: .finished, some) == "3 holds to look over. " + missing("1 hold"))
        #expect(RecognitionWords(some, now: 90).more.isEmpty)
    }

    /// The instance sends suggested pull directions only to who may edit the holds.
    @MainActor @Test(arguments: [true, false])
    func whoMayNotEditWaitsForNoPullDirections(mayEdit: Bool) {
        let stream = RecognitionMadeUpStream(holds: 4)
        let model = RecognitionLiveModel(mayEdit: mayEdit, clock: { 0 })
        model.take(RecognitionBatch(
            pieces: [.found(4), stream.boxes, stream.outlines, .saving, .directing(4)], isBacklog: true))
        #expect(model.words.title == (mayEdit ? "Finding pull directions" : "Saving the holds"))
        #expect(model.words.bars.count == (mayEdit ? 3 : 2))
        // It can turn out while the search runs.
        model.mayEdit.toggle()
        #expect(model.words.bars.count == (mayEdit ? 2 : 3))
        model.mayEdit.toggle()
        model.take(RecognitionBatch(pieces: [.finished], isBacklog: true))
        #expect(model.layout.arrows.isEmpty && model.words.bars.count == (mayEdit ? 3 : 2))
        #expect(mayEdit || model.words.more.isEmpty)
    }

    @Test func volumesAreShownAndNotCounted() {
        var show = RecognitionShow()
        let box = CGRect(x: 0.1, y: 0.1, width: 0.1, height: 0.1)
        show.take(.found(1), now: 0, atOnce: true)
        show.take(.holds([RecognitionHold(id: 0, box: box), RecognitionHold(id: 1, box: box, isVolume: true)]), now: 0, atOnce: true)
        #expect(show.holds.count == 2 && show.count(showing: .box, at: 0) == 1)
        show.take(.finished, now: 0, atOnce: true)
        #expect(RecognitionWords(show, now: 0).title == "1 hold found")
        // Never traced: it stays the circle it is stored as.
        #expect(show.count(showing: .outline, at: 0) == 1)
    }

    @Test func aHoldSentAgainIsReplacedAndNotPlayedAgain() {
        let stream = RecognitionMadeUpStream(holds: 5)
        var show = RecognitionShow()
        for piece in [.found(5), stream.boxes, stream.outlines] {
            show.take(piece, now: 0, atOnce: true)
        }
        show.take(stream.outlines, now: 1)
        #expect(show.motion.isStill && show.holds.count == 5)
    }

    @Test func voiceOverHearsFewLines() {
        let stream = RecognitionMadeUpStream(holds: 50)
        var show = RecognitionShow()
        let lines = stream.whole.compactMap { piece -> String? in
            show.take(piece, now: 0, atOnce: true)
            return RecognitionWords.announcement(after: piece, show)
        }
        #expect(lines.count == 4)
    }

    @MainActor @Test func theModelSettlesAndRests() {
        var time = 0.0
        let model = RecognitionLiveModel(clock: { time })
        model.drawn(at: CGSize(width: 390, height: 390), zoom: 1)
        model.take(RecognitionBatch(pieces: RecognitionMadeUpStream(holds: 10).whole))
        #expect(!model.isIdle)
        time = 2
        model.step()
        // The frame closes round the photo, then all is still.
        #expect(!model.isIdle && model.words.kind == .done)
        time = 3
        model.step()
        #expect(model.isIdle)
        #expect(model.kept.levels.count == 10)
    }

    /// 1,200 holds are laid out beside the main actor; what arrives meanwhile is not lost.
    @MainActor @Test func aLargeWallIsLaidOutWithWhatCameMeanwhile() async throws {
        let model = RecognitionLiveModel(clock: { 0 })
        let stream = RecognitionMadeUpStream(holds: 1200, columns: 40)
        model.drawn(at: CGSize(width: 390, height: 390), zoom: 1)
        model.take(RecognitionBatch(pieces: [.found(1200), stream.boxes], isBacklog: true))
        #expect(model.layout.outlines.isEmpty)
        model.take(RecognitionBatch(pieces: [stream.outlines, stream.pulls()], isBacklog: true))
        for _ in 0..<500 where model.kept.levels.count < 1200 || model.layout.outlines.isEmpty {
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(model.layout.outlines[5]?.points.count == 48)
        model.drawn(at: CGSize(width: 1170, height: 1170), zoom: 3)
        for _ in 0..<500 where model.layout.size.width < 1000 {
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(model.layout.size.width == 1170 && !model.layout.arrows.isEmpty)
    }

    @MainActor @Test func aBacklogIsTakenOverAtOnce() {
        let model = RecognitionLiveModel(clock: { 0 })
        let stream = RecognitionMadeUpStream(holds: 4)
        model.take(RecognitionBatch(pieces: [.found(4), stream.boxes, stream.outlines], isBacklog: true))
        #expect(model.show.motion.isStill && model.announcement == "4 holds found so far.")
    }
}
