import Foundation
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
        #expect(boxes.pieces.last == .found(1))
        let done = translator.batch(for: try answer(Self.json("Done", 3, traced: true)))
        #expect(done.pieces.last == .finished(hasPulls: false))
        #expect(translator.version == 3)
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
        let direction = RecognitionAnswer.Pull(dx: 0, dy: 1, certainty: certainty).direction
        #expect((direction == .sure(CGVector(dx: 0, dy: 1))) == isSure)
    }

    @Test(arguments: [(204, ""), (404, "")])
    func nothingToWatchLeavesThePlaceAsItWas(status: Int, text: String) async {
        let (session, base) = StubURLProtocol.session { _ in (status, Data(text.utf8)) }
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
