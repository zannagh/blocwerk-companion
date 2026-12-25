import Foundation
import Testing
@testable import Blocwerk

/// The wall's border: its routes, the one hold it is drawn as, and what drawing, removing and saving send.
@MainActor
struct WallBorderTests {
    private let wall = UUID(uuidString: "5C97D764-DE30-4729-876A-057113711C6A")!
    private static let panel = #""panelId":"7a000000-0000-4000-8000-000000000001""#
    private static let triangle = #"[{"dx":0.1,"dy":0.1},{"dx":0.9,"dy":0.1},{"dx":0.5,"dy":0.8}]"#

    private static func answer(_ points: String = triangle, canEdit: Bool = true) -> (Int, Data) {
        (200, Data("{\(panel),\"points\":\(points),\"canEdit\":\(canEdit)}".utf8))
    }

    /// A model on a stubbed instance that reads `read` and answers a save with `put`.
    private func model(
        read: (Int, Data) = answer(), put: (Int, Data) = answer("[]")
    ) async -> (model: WallBorderModel, base: URL) {
        let (session, base) = StubURLProtocol.session { $0.httpMethod == "PUT" ? put : read }
        let client = APIClient(baseURL: base, session: session)
        let model = WallBorderModel(source: .instance(client, wallId: wall))
        await model.load()
        return (model, base)
    }

    private func sent(_ base: URL) throws -> [DocumentPoint] {
        let request = try #require(StubURLProtocol.recorded(for: base).last)
        #expect(request.httpMethod == "PUT")
        #expect(request.url?.path() == "/api/v1/walls/5c97d764-de30-4729-876a-057113711c6a/border")
        let body = try JSONDecoder().decode([String: [DocumentPoint]].self, from: request.httpBody ?? Data())
        return try #require(body["points"])
    }

    private func isClose(_ a: [DocumentPoint], _ b: [DocumentPoint]) -> Bool {
        a.count == b.count && zip(a, b).allSatisfy { abs($0.dx - $1.dx) < 1e-9 && abs($0.dy - $1.dy) < 1e-9 }
    }

    @Test func theBorderIsReadFromItsRouteAndIsTheOnlyPickedHold() async throws {
        let (model, base) = await model()
        let request = try #require(StubURLProtocol.recorded(for: base).first)
        #expect(request.httpMethod == "GET")
        #expect(request.url?.path() == "/api/v1/walls/5c97d764-de30-4729-876a-057113711c6a/border")
        #expect(model.phase == .ready && model.canEdit && !model.canSave)
        #expect(model.session?.isShaping == true)
        #expect(model.session?.model.selectedId == model.border?.id)
    }

    @Test func thePointsComeBackAsTheyWentIn() throws {
        let points = WallBorderShape.start + [DocumentPoint(dx: 0.123456789, dy: 1.0 / 3)]
        let hold = try #require(WallBorderShape.holds(points).first)
        #expect(isClose(WallBorderShape.points(EditedHold(hold)), points))
        #expect(WallBorderShape.holds([]).isEmpty)
    }

    @Test func whatIsSentStaysOnThePhoto() throws {
        let beyond = [
            DocumentPoint(dx: -0.01, dy: 0.5), DocumentPoint(dx: 1.01, dy: -0.005), DocumentPoint(dx: 0.5, dy: 1.009),
        ]
        let hold = try #require(WallBorderShape.holds(beyond).first)
        let kept = WallBorderShape.points(EditedHold(hold))
        #expect(isClose(kept, [DocumentPoint(dx: 0, dy: 0.5), DocumentPoint(dx: 1, dy: 0), DocumentPoint(dx: 0.5, dy: 1)]))
    }

    @Test func moreThanTwoHundredPointsAreNotSent() async {
        let many = (0..<201).map { step in
            let angle = Double(step) * 2 * .pi / 201
            return "{\"dx\":\(0.5 + 0.4 * cos(angle)),\"dy\":\(0.5 + 0.4 * sin(angle))}"
        }
        let (model, base) = await model(read: Self.answer("[\(many.joined(separator: ","))]"))
        model.session?.model.change(model.border!.id) { $0.x = 0.501 }
        #expect(model.canSave)
        await model.save()
        #expect(model.failure == "The border can have at most 200 points.")
        #expect(StubURLProtocol.recorded(for: base).count == 1 && model.hasChanges)
    }

    @Test func drawingIsOneStepAndSendsTheStartingLine() async throws {
        let saved = #"[{"dx":0.2,"dy":0.2},{"dx":0.8,"dy":0.2},{"dx":0.5,"dy":0.7}]"#
        let (model, base) = await model(read: Self.answer("[]"), put: Self.answer(saved))
        #expect(model.border == nil && !model.canSave)
        model.draw()
        #expect(model.border != nil && model.canSave && model.session?.isShaping == true)
        model.undo()
        #expect(model.border == nil && !model.hasChanges && !model.canUndo)
        model.redo()
        #expect(model.session?.isShaping == true)
        await model.save()
        #expect(isClose(try sent(base), WallBorderShape.start))
        // What the instance answered is the border now.
        #expect(isClose(WallBorderShape.points(try #require(model.border)), [
            DocumentPoint(dx: 0.2, dy: 0.2), DocumentPoint(dx: 0.8, dy: 0.2), DocumentPoint(dx: 0.5, dy: 0.7),
        ]))
        #expect(!model.hasChanges && !model.canSave && !model.canUndo && model.failure == nil)
        #expect(model.session?.model.notice == nil && model.session?.isShaping == true)
    }

    @Test func removingCanBeUndoneAndSendsNoPoints() async throws {
        let (model, base) = await model()
        model.remove()
        #expect(model.border == nil && model.canSave)
        model.undo()
        #expect(model.border != nil && !model.hasChanges && model.session?.isShaping == true)
        model.remove()
        await model.save()
        #expect(try sent(base).isEmpty)
        #expect(model.border == nil && !model.hasChanges)
    }

    @Test func aRefusalKeepsItsWordsAndTheChanges() async {
        let (model, _) = await model(put: (400, Data(#"{"message":"The border crosses itself."}"#.utf8)))
        model.remove()
        await model.save()
        #expect(model.failure == "The border crosses itself.")
        #expect(model.hasChanges && !model.isUnsure)
    }

    @Test func aLostAnswerKeepsTheChangesAndStaysSaveable() async {
        let (model, base) = await model(put: (StubURLProtocol.noAnswer, Data()))
        model.remove()
        await model.save()
        #expect(model.failure == HoldEditorText.message(for: URLError(.timedOut)))
        #expect(model.hasChanges && model.canSave)
        model.undo()
        #expect(!model.hasChanges && model.canSave)
        await model.save()
        #expect(StubURLProtocol.recorded(for: base).count { $0.httpMethod == "PUT" } == 2)
    }

    @Test func aWallWithoutAPhotoSaysSo() async {
        let (model, _) = await model(read: (200, Data(#"{"panelId":null,"points":[],"canEdit":true}"#.utf8)))
        #expect(model.phase == .unavailable("This wall has no photo to draw a border on."))
        #expect(model.session == nil)
    }

    @Test func aMissingRouteOrWallSaysSo() async {
        let (model, _) = await model(read: (404, Data()))
        #expect(model.phase == .unavailable(WallBorderText.missing))
    }

    @Test func whoIsNotAnAdminChangesNothing() async {
        let (model, base) = await model(read: Self.answer(canEdit: false))
        #expect(model.border != nil && !model.canEdit)
        model.remove()
        await model.save()
        #expect(model.border != nil && !model.hasChanges && !model.canSave)
        #expect(StubURLProtocol.recorded(for: base).count == 1)
    }
}
