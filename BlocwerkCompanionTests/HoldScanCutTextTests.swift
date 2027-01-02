import Foundation
import Testing
@testable import Blocwerk

/// A clipped hold does not pass as a clean one.
struct HoldScanCutTextTests {
    private func result(height: Float?, free: Bool?) -> HoldScanResult {
        HoldScanResult(
            pictures: 34, size: [0.07, 0.05, 0.01], triangles: 948, modelBytes: 1, cutHeight: height, isFree: free)
    }

    private func freeLine(_ result: HoldScanResult) -> String? {
        HoldTimesText.numbers(of: result).first { $0.title == "Free of wall and neighbours" }?.value
    }

    @Test(arguments: [Float(0.003), 0.005])
    func aLowCutSaysNothing(height: Float) {
        let clean = result(height: height, free: true)

        #expect(HoldCutText.warning(for: clean) == nil)
        #expect(freeLine(clean) == "Yes")
    }

    @Test(arguments: [(Float(0.008), 8), (0.012, 12)])
    func aHighCutSaysHowMuchIsMissing(height: Float, missing: Int) throws {
        let clipped = result(height: height, free: true)

        let warning = try #require(HoldCutText.warning(for: clipped))
        #expect(warning.contains("touches a neighbour"))
        #expect(warning.contains("back \(missing) mm are missing"))
        #expect(freeLine(clipped) == "Yes, but its back \(missing) mm are missing")
    }

    @Test func ofAClosedModelTheBackIsSaidToBeAGuess() throws {
        var closed = result(height: 0.012, free: true)
        closed.closed = true

        let warning = try #require(HoldCutText.warning(for: closed))

        #expect(warning.contains("back 12 mm of the hold were not measured"))
        #expect(!warning.contains("missing"))
    }

    @Test func aHoldThatIsNotFreeSaysSoFirst() throws {
        let stuck = result(height: 0.012, free: false)

        let warning = try #require(HoldCutText.warning(for: stuck))
        #expect(warning.hasPrefix("Some wall or a neighbour may still be part"))
        #expect(warning.contains("12 mm"))
        #expect(freeLine(stuck) == "No")
    }

    @Test func aLooseHoldHasNoWarning() {
        #expect(HoldCutText.warning(for: result(height: nil, free: nil)) == nil)
    }

    @Test func theRecordKeepsTheHeight() throws {
        let data = try JSONEncoder().encode(result(height: 0.012, free: true))

        #expect(try JSONDecoder().decode(HoldScanResult.self, from: data).cutHeight == 0.012)
    }
}
