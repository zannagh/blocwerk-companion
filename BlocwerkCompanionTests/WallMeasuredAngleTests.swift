import Foundation
import Testing
@testable import Blocwerk

struct WallMeasuredAngleTests {
    private func segment(_ name: String, angle: Int, measured: Double?, kind: String = "Wall") -> WallDocumentSegment {
        WallDocumentSegment(id: UUID(), name: name, kind: kind, angle: angle, measuredAngle: measured)
    }

    private func wall(_ segments: [WallDocumentSegment]?) -> WallDocument {
        var wall = WallDocument(v: 1, wallId: UUID(), name: "W", description: nil, angle: 45, generation: 0, photoSha: nil, panels: [])
        wall.segments = segments
        return wall
    }

    private func document(segments: String?) -> String {
        let list = segments.map { #","segments":[\#($0)]"# } ?? ""
        return #"{"v":1,"wallId":"\#(UUID().uuidString)","name":"W","description":null,"angle":45,"generation":0,"photoSha":null,"panels":[]\#(list)}"#
    }

    private func segmentJSON(measured: String?) -> String {
        let field = measured.map { #","measuredAngle":\#($0)"# } ?? ""
        return #"{"id":"\#(UUID().uuidString)","name":"Main wall","kind":"Wall","angle":45,"yaw":0,"sortOrder":0,"points":[{"x":0,"y":0}]\#(field)}"#
    }

    @Test func theMeasuredAngleDecodes() throws {
        let json = document(segments: segmentJSON(measured: "44.3"))
        let decoded = try DocumentDecoder.decode(WallDocument.self, from: Data(json.utf8))

        #expect(decoded.segments?.first?.measuredAngle == 44.3)
        #expect(decoded.segments?.first?.angle == 45)
        #expect(WallMeasuredAngles.lines(for: decoded) == ["Wall angle: set 45° · measured 44°, overhang"])
    }

    @Test func anOlderServerSendsNoFieldAndNothingShows() throws {
        let json = document(segments: segmentJSON(measured: nil))
        let decoded = try DocumentDecoder.decode(WallDocument.self, from: Data(json.utf8))

        #expect(decoded.segments?.count == 1)
        #expect(decoded.segments?.first?.measuredAngle == nil)
        #expect(WallMeasuredAngles.lines(for: decoded).isEmpty)
    }

    @Test func aNullFieldAndAMissingSegmentListShowNothing() throws {
        let null = try DocumentDecoder.decode(
            WallDocument.self, from: Data(document(segments: segmentJSON(measured: "null")).utf8))
        let none = try DocumentDecoder.decode(WallDocument.self, from: Data(document(segments: nil).utf8))

        #expect(null.segments?.first?.measuredAngle == nil)
        #expect(none.segments == nil)
        #expect(WallMeasuredAngles.lines(for: null).isEmpty && WallMeasuredAngles.lines(for: none).isEmpty)
    }

    @Test func severalSegmentsAreNamedInTheWallsOrder() {
        let lines = WallMeasuredAngles.lines(for: wall([
            segment("Main wall", angle: 45, measured: 44.3),
            segment("Unmeasured", angle: 20, measured: nil),
            segment("Slab", angle: 0, measured: -7.96),
            segment("Floor", angle: 90, measured: 89, kind: "Floor")
        ]))

        #expect(lines == ["Main wall: set 45° · measured 44°, overhang", "Slab: set 0° · measured 8° slab"])
    }

    @Test func oneMeasuredSegmentAmongOthersIsNotNamed() {
        let lines = WallMeasuredAngles.lines(for: wall([
            segment("Main wall", angle: 45, measured: 64.5),
            segment("Unmeasured", angle: 20, measured: nil)
        ]))

        #expect(lines == ["Wall angle: set 45° · measured 65°, steep overhang"])
    }

    @Test func wordsFollowTheSignAndTheRange() {
        #expect(WallMeasuredAngles.words(-10) == "10° slab")
        #expect(WallMeasuredAngles.words(0) == "vertical")
        #expect(WallMeasuredAngles.words(8) == "8°, slight overhang")
        #expect(WallMeasuredAngles.words(45) == "45°, overhang")
        #expect(WallMeasuredAngles.words(90) == "90°, roof")
        #expect(WallMeasuredAngles.words(120) == "120°")
        #expect(WallMeasuredAngles.words(1.6) == "vertical")
        #expect(WallMeasuredAngles.words(-2.4) == "vertical")
        #expect(WallMeasuredAngles.words(14.4) == "14°, slight overhang")
        #expect(WallMeasuredAngles.words(20) == "20°, gentle overhang")
        #expect(WallMeasuredAngles.words(80) == "80°, roof")
        #expect(WallMeasuredAngles.lines(for: wall([segment("A", angle: 0, measured: .nan)])).isEmpty)
    }

    @Test func theScanSummarySaysTheSameWords() {
        #expect(MeasuredAngleText.text(8) == "8°, slight overhang")
        #expect(MeasuredAngleText.text(120) == "120°")
        #expect(MeasuredAngleText.text(0) == "Vertical")
    }

    @Test(arguments: [
        (-2.5, "3° slab"), (2.5, "3°, slight overhang"), (14.5, "15°, gentle overhang"), (34.5, "35°, overhang"),
        (59.5, "60°, steep overhang"), (79.5, "80°, roof"), (90.5, "91°"), (2.4, "vertical"), (14.4, "14°, slight overhang")
    ])
    func theRoundingBoundariesReadAsOnTheWeb(_ angle: Double, _ expected: String) {
        #expect(WallMeasuredAngles.words(angle) == expected)
    }

    @Test(arguments: [1e30, -1e30, 180.5, Double.infinity, -Double.infinity, Double.nan])
    func aValueThatIsNoWallAngleShowsNoLine(_ angle: Double) {
        #expect(WallMeasuredAngles.words(angle) == nil)
        #expect(WallMeasuredAngles.lines(for: wall([segment("A", angle: 45, measured: angle)])).isEmpty)
    }

    @Test func aHugeStoredValueDecodesAndShowsNoLine() throws {
        let json = document(segments: segmentJSON(measured: "1e30"))
        let decoded = try DocumentDecoder.decode(WallDocument.self, from: Data(json.utf8))

        #expect(decoded.segments?.first?.measuredAngle == 1e30)
        #expect(WallMeasuredAngles.lines(for: decoded).isEmpty)
    }

    @Test func aSegmentOfAnUnknownKindDecodesAndShowsNoLine() throws {
        let kickboard = #"{"id":"\#(UUID().uuidString)","name":"Kick","kind":"Kickboard","angle":0,"measuredAngle":1.5}"#
        let json = document(segments: kickboard + "," + segmentJSON(measured: "44.3"))
        let decoded = try DocumentDecoder.decode(WallDocument.self, from: Data(json.utf8))

        #expect(decoded.segments?.map(\.kind) == ["Kickboard", "Wall"])
        #expect(WallMeasuredAngles.lines(for: decoded) == ["Wall angle: set 45° · measured 44°, overhang"])
    }

    @Test func aSegmentTheAppCannotReadIsLeftOutAndTheWallStillReads() throws {
        let bad = [
            #"{"name":"No id","kind":"Wall","angle":45}"#,
            #"{"id":"\#(UUID().uuidString)","kind":"Wall","angle":45}"#,
            #"{"id":"\#(UUID().uuidString)","name":"No kind","angle":45}"#,
            #"{"id":"\#(UUID().uuidString)","name":"No angle","kind":"Wall"}"#,
            #"{"id":"\#(UUID().uuidString)","name":"Words","kind":"Wall","angle":45,"measuredAngle":"steep"}"#,
            "7"
        ]
        let json = document(segments: (bad + [segmentJSON(measured: "44.3")]).joined(separator: ","))
        let decoded = try DocumentDecoder.decode(WallDocument.self, from: Data(json.utf8))

        #expect(decoded.name == "W" && decoded.angle == 45)
        #expect(decoded.segments?.map(\.name) == ["Main wall"])
        #expect(WallMeasuredAngles.lines(for: decoded) == ["Wall angle: set 45° · measured 44°, overhang"])
    }

    @Test func aSegmentListThatIsNoListReadsAsNone() throws {
        let json = #"{"v":1,"wallId":"\#(UUID().uuidString)","name":"W","description":null,"angle":45,"generation":0,"photoSha":null,"panels":[],"segments":{"a":1},"underMaintenance":true}"#
        let decoded = try DocumentDecoder.decode(WallDocument.self, from: Data(json.utf8))

        #expect(decoded.segments == nil && decoded.underMaintenance == true)
    }

    @Test func theDocumentStillEncodesAndReadsBack() throws {
        let original = wall([segment("Main wall", angle: 45, measured: 44.3)])
        let back = try JSONDecoder().decode(WallDocument.self, from: JSONEncoder().encode(original))

        #expect(back == original)
    }
}
