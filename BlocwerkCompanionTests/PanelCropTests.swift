import Foundation
import Synchronization
import Testing
@testable import Blocwerk

@MainActor
struct PanelCropTests {
    private let wall = UUID(uuidString: "5C97D764-DE30-4729-876A-057113711C6A")!
    private let panel = UUID(uuidString: "7A000000-0000-4000-8000-0000000000A1")!
    private let preview = #"{"removedHoldIds":["7a000000-0000-4000-8000-000000000001"],"keptHoldCount":41,"boulders":[{"id":"7a000000-0000-4000-8000-0000000000b1","name":"Edge","grade":"6a","isActive":true}]}"#

    @Test func theBoxStaysInsideAndKeepsATenth() {
        let rect = PanelCropGeometry.resized(.full, corner: .topLeft, dx: 0.95, dy: -0.2)
        #expect(abs(rect.width - 0.1) < 1e-9)
        #expect(rect.top == 0)
        let moved = PanelCropGeometry.moved(PanelCropRect(left: 0.2, top: 0.2, width: 0.5, height: 0.5), dx: 0.6, dy: -0.4)
        #expect(moved == PanelCropRect(left: 0.5, top: 0, width: 0.5, height: 0.5))
        #expect(PanelCropRect.full.isFull)
        #expect(PanelCropText.status(PanelCropRect(left: 0, top: 0, width: 0.9, height: 1), cut: 2)
            == "Keeps 90 % × 100 % of the photo · 2 holds would be removed")
    }

    /// As the instance counts: the red holds and "n holds would be removed" are the ones its question then names.
    @Test func onlyAHoldWhollyOutsideIsCut() {
        let rect = PanelCropRect(left: 0.1, top: 0, width: 0.8, height: 0.9)
        let circle = { (x: Double, y: Double) in EditedHold(x: x, y: y, radius: 0.03) }
        #expect(!PanelCropCutoff.isCutOff(circle(0.5, 0.5), by: rect))
        // The centre is outside, an edge reaches in.
        #expect(!PanelCropCutoff.isCutOff(circle(0.92, 0.5), by: rect))
        #expect(!PanelCropCutoff.isCutOff(circle(0.5, 0.92), by: rect))
        #expect(PanelCropCutoff.isCutOff(circle(0.95, 0.5), by: rect))
        #expect(PanelCropCutoff.isCutOff(circle(0.05, 0.5), by: rect))
        #expect(PanelCropCutoff.isCutOff(circle(0.5, 0.95), by: rect))
        // Beside the corner: its box would touch the crop, its shape does not.
        #expect(PanelCropCutoff.isCutOff(circle(0.928, 0.928), by: rect))
        // The outline decides, not the radius.
        var drawn = circle(0.95, 0.5)
        drawn.outline = HoldShape(
            corners: [DocumentPoint(dx: -0.06, dy: 0), DocumentPoint(dx: 0.02, dy: -0.02), DocumentPoint(dx: 0.02, dy: 0.02)])
        #expect(!PanelCropCutoff.isCutOff(drawn, by: rect))
        drawn.x = 0.97
        #expect(PanelCropCutoff.isCutOff(drawn, by: rect))
    }

    @Test func aCropThatCutsHoldsAsksFirstThenSendsTheConfirmation() async throws {
        let (session, base) = StubURLProtocol.session { [preview] request in
            switch request.httpMethod {
            case "GET": return (200, Data(#"{"isCropped":false,"crop":null,"photoRevision":3,"removedHoldCount":0}"#.utf8))
            default:
                let body = (try? JSONSerialization.jsonObject(with: request.httpBody ?? Data()) as? [String: Any]) ?? [:]
                let applied = body["confirmRemovals"] as? Bool == true
                return (200, Data(#"{"applied":\#(applied),"preview":\#(preview),"photoRevision":\#(applied ? 4 : 3),"historicBoulderCount":1,"revertedFromJournal":false,"holdsNotRestored":0}"#.utf8))
            }
        }
        let model = PanelCropModel(wallId: wall, panelId: panel, client: APIClient(baseURL: base, session: session))
        await model.load()
        model.rect = PanelCropRect(left: 0.05, top: 0, width: 0.9, height: 1)
        await model.save()
        let confirm = try #require(model.confirm)
        #expect(PanelCropText.confirmQuestion(confirm) == "Are you sure? This crop removes 1 hold that would no longer be on the photo.")
        // The box is frozen while the warning shows; a change that slipped through does not change what is cropped.
        #expect(model.warned == PanelCropRect(left: 0.05, top: 0, width: 0.9, height: 1))
        model.rect = PanelCropRect(left: 0.3, top: 0, width: 0.5, height: 1)
        #expect(!model.changed)
        await model.cropAnyway()
        #expect(model.done == "Panel photo cropped; 1 hold removed")
        #expect(model.changed)
        let put = try #require(StubURLProtocol.recorded(for: base).last)
        #expect(put.url?.path() == "/api/v1/walls/5c97d764-de30-4729-876a-057113711c6a/panels/7a000000-0000-4000-8000-0000000000a1/crop")
        let body = try #require(try JSONSerialization.jsonObject(with: put.httpBody ?? Data()) as? [String: Any])
        #expect(body["photoRevision"] as? Int == 3)
        #expect(body["left"] as? Double == 0.05)
    }

    @Test func aStalePhotoSaysSoInTheInstancesWords() async {
        let stale = "The panel photo changed since the crop was drawn on it. Read the crop again and draw it on the current photo."
        let (session, base) = StubURLProtocol.session { request in
            request.httpMethod == "GET"
                ? (200, Data(#"{"isCropped":true,"crop":{"left":0,"top":0,"width":0.8,"height":1},"photoRevision":1,"removedHoldCount":2}"#.utf8))
                : (409, Data(#"{"message":"\#(stale)"}"#.utf8))
        }
        let model = PanelCropModel(wallId: wall, panelId: panel, client: APIClient(baseURL: base, session: session))
        await model.load()
        #expect(model.state?.removedHoldCount == 2)
        model.rect = PanelCropRect(left: 0.1, top: 0, width: 0.9, height: 1)
        await model.save()
        #expect(model.error == stale)
        #expect(StubURLProtocol.recorded(for: base).filter { $0.httpMethod == "GET" }.count == 2)
        #expect(!model.changed)
    }

    @Test func undoSaysWhatCameBack() throws {
        let json = #"{"applied":true,"preview":{"removedHoldIds":[],"keptHoldCount":3,"boulders":[]},"photoRevision":0,"historicBoulderCount":0,"revertedFromJournal":false,"holdsNotRestored":2}"#
        let result = try DocumentDecoder.decode(PanelCropResult.self, from: Data(json.utf8))
        #expect(PanelCropText.undone(result) == "Crop undone (photo only): the panel was edited since, so 2 removed holds stay deleted")
    }
}
