import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// The instance's answers about a running recognition, turned into what the view draws.
struct RecognitionFeedTests {
    private nonisolated static let attempt = "6b1b0c2e-1111-4a6f-9c11-00000000aa01"

    private nonisolated static func json(_ stage: String, _ version: Int, traced: Bool? = nil) -> String {
        let hold = traced.map {
            """
            {"id":7,"x":0.1,"y":0.2,"width":0.1,"height":0.1,"volume":false,"traced":\($0),"shape":null,"color":null}
            """
        }
        return """
        {"attempt":"\(attempt)","version":\(version),"stage":"\(stage)","holdCount":1,"volumeCount":0,"tracedCount":0,
        "holds":[\(hold ?? "")]}
        """
    }

    private func answer(_ text: String) throws -> RecognitionAnswer {
        try DocumentDecoder.decode(RecognitionAnswer.self, from: Data(text.utf8))
    }

    @Test func aRunGoesFromTheFrameToDone() throws {
        var translator = RecognitionTranslator()
        let first = translator.batch(for: try answer(Self.json("Detecting", 1)))
        #expect(first.pieces.count == 1 && !first.isBacklog)
        let boxes = translator.batch(for: try answer(Self.json("Outlining", 2, traced: false)))
        // The place is the middle of the box, and the count is the instance's.
        guard boxes.pieces.first == .found(1), case .holds(let holds)? = boxes.pieces.last else {
            Issue.record("no holds"); return
        }
        #expect(abs((holds.first?.box.minX ?? 0) - 0.05) < 1e-9 && abs((holds.first?.box.midY ?? 0) - 0.2) < 1e-9)
        let done = translator.batch(for: try answer(Self.json("Done", 3, traced: true)))
        #expect(done.pieces.last == .finished)
        #expect(translator.version == 3)
    }

    /// From app API 1.20.0; an older instance goes from Saving to Done and never says a count.
    @Test func pullDirectionsComeAfterTheHoldsAreStored() throws {
        var translator = RecognitionTranslator()
        _ = translator.batch(for: try answer(Self.json("Outlining", 1, traced: true)))
        #expect(translator.batch(for: try answer(Self.json("Saving", 2))).pieces == [.saving])
        let counted = { (version: Int) in
            Self.json("Directing", version, traced: true)
                .replacingOccurrences(of: "\"tracedCount\":0", with: "\"tracedCount\":0,\"directionCount\":4,\"directedCount\":1")
                .replacingOccurrences(of: "\"color\":null", with: "\"color\":null,\"proposedPull\":{\"dx\":0,\"dy\":0.1,\"certainty\":4}")
        }
        let first = translator.batch(for: try answer(counted(3))).pieces
        guard first.first == .directing(4), case .holds(let holds)? = first.last else {
            Issue.record("no pull directions"); return
        }
        #expect(holds.first?.pull == .unsure(CGVector(dx: 0, dy: 0.1)))
        #expect(!translator.batch(for: try answer(counted(4))).pieces.contains(.directing(4)))
        // A page opened now shows the live view only while more may come.
        #expect(try answer(Self.json("Directing", 4)).isRunning && !(try answer(Self.json("Done", 5)).isRunning))
        // Only from 1.21.0 does the end say whether the missing ones are still worked on.
        var later = translator
        #expect(translator.batch(for: try answer(Self.json("Done", 5))).pieces == [.finished])
        let pending = Self.json("Done", 5)
            .replacingOccurrences(of: "\"tracedCount\":0", with: "\"tracedCount\":0,\"directionsPending\":true")
        #expect(later.batch(for: try answer(pending)).pieces == [.goesOn(true), .finished])
    }

    @Test func whatIsThereOnTheFirstLookIsABacklog() throws {
        var translator = RecognitionTranslator()
        #expect(translator.batch(for: try answer(Self.json("Outlining", 4, traced: true))).isBacklog)
    }

    @Test func anotherAttemptStartsOver() throws {
        var translator = RecognitionTranslator()
        _ = translator.batch(for: try answer(Self.json("Outlining", 1, traced: false)))
        let other = Self.json("Detecting", 1).replacingOccurrences(of: "aa01", with: "aa02")
        #expect(translator.batch(for: try answer(other)).pieces.first == .restart)
    }

    @Test(arguments: [(5.9, false), (6.0, true)])
    func certaintySaysHowADirectionIsDrawn(certainty: Double, isSure: Bool) {
        let direction = ProposedPull(dx: 0, dy: 1, certainty: certainty).direction
        #expect((direction == .sure(CGVector(dx: 0, dy: 1))) == isSure)
    }

    @Test func aSearchThatIsOverIsLeftToThePage() throws {
        var translator = RecognitionTranslator()
        #expect(translator.batch(for: try answer(Self.json("Done", 9, traced: true))).pieces == [.unavailable])
    }

    /// The page can open a moment before the search begins; whoever waited sees all of it.
    @Test func aSearchThatBeginsLaterIsWatchedFromItsStart() async throws {
        let answers = [nil, nil, try answer(Self.json("Outlining", 2, traced: false)), try answer(Self.json("Done", 3, traced: true))]
        let calls = Mutex(0)
        let feed = RecognitionFeed.stream(every: .zero) { _, _ in
            answers[calls.withLock { count in defer { count += 1 }; return min(count, 3) }]
        }
        var batches: [RecognitionBatch] = []
        for await batch in feed {
            batches.append(batch)
        }
        #expect(batches.count == 3 && batches[0].pieces == [.unavailable])
        #expect(!batches[1].isBacklog && batches[2].pieces.last == .finished)
    }

    @Test func anOlderInstanceLeavesThePlaceAsItWas() async {
        let (session, base) = StubURLProtocol.session { _ in (404, Data()) }
        let client = APIClient(baseURL: base, session: session)
        let feed = RecognitionFeed.stream(every: .zero) { attempt, since in
            try await client.recognition(.wall(UUID()), attempt: attempt, since: since)
        }
        var pieces: [RecognitionPiece] = []
        for await batch in feed {
            pieces += batch.pieces
        }
        #expect(pieces == [.unavailable])
    }
}
