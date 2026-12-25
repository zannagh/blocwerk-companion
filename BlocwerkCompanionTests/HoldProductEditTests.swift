import Foundation
import Testing
@testable import Blocwerk

/// A hold's product as an edit: sent, undone, replayed, forgotten at a "Changed" mark and copied.
@MainActor
struct HoldProductEditTests {
    private typealias Panel = HoldDirectionPanel
    private let id = HoldDirectionPanel.first
    private let jug = HoldProductSamples.jug.id
    private let crimp = HoldProductSamples.crimp.id

    private func open(revision: Int? = 3) async -> Panel {
        await Panel.open([Panel.hold(revision: revision, productId: jug)])
    }

    @Test(arguments: [3, nil]) func itIsSentOnlyWhenChangedAndNullClears(revision: Int?) async throws {
        let panel = await open(revision: revision), model = panel.model
        model.change(id) { $0.color = "red" }
        #expect(!(try Panel.body(model.batch)).contains("productId"))
        model.change(id) { $0.productId = crimp }
        #expect(try Panel.body(model.batch).contains(#""productId":"7e000000-0000-4000-8000-000000000002""#))
        model.change(id) { $0.productId = nil }
        #expect(try Panel.body(model.batch).contains(#""productId":null"#))
    }

    @Test func aChoiceIsUndoneAndRedoneWithItsWords() async {
        let panel = await open(), model = panel.model, session = panel.session
        model.change(id) { $0.productId = crimp }
        session.undo()
        #expect(session.stepNotice?.text == "Undone: changing the product")
        #expect(model.holds.first?.productId == jug && !model.hasChanges)
        session.redo()
        #expect(session.stepNotice?.text == "Redone: changing the product")
        #expect(model.holds.first?.productId == crimp)
    }

    @Test func aReplayKeepsOursAndCountsAClash() {
        let base = EditedHold(Panel.hold(productId: jug))
        var mine = base, now = base
        mine.productId = nil
        #expect(mine.replayed(from: base, onto: now).hold.productId == nil)
        now.productId = crimp
        let (hold, clashed) = mine.replayed(from: base, onto: now)
        #expect(hold.productId == crimp && clashed)
        #expect(base.replayed(from: base, onto: now).hold.productId == crimp)
    }

    @Test func theMarkTakesItOffAndLettingGoBringsItBack() async throws {
        let model = await open().model
        model.toggleMarked(id)
        #expect(model.holds.first?.productId == nil && model.batch.updated.isEmpty)
        model.toggleMarked(id)
        #expect(model.holds.first?.productId == jug && !model.hasChanges)
    }

    /// Also the same product chosen again after the mark: the instance has forgotten it.
    @Test(arguments: [true, false]) func oneChosenAfterTheMarkIsSent(isTheSame: Bool) async throws {
        let model = await open().model
        let chosen = isTheSame ? jug : crimp
        model.toggleMarked(id)
        model.change(id) { $0.productId = chosen }
        let update = try #require(model.batch.updated.first)
        #expect(update.productId == .some(chosen) && model.batch.markedChanged == [id] && update.sendsForgettable)
        model.toggleMarked(id)
        #expect(model.holds.first?.productId == chosen)
    }

    @Test func aProductForgottenByOurUnansweredMarkIsNobodyElses() {
        let read = EditedHold(Panel.hold(productId: jug))
        var sent = read
        sent.productId = nil
        var unanswered = UnansweredHold()
        unanswered.add(sent, isMarked: true)
        var now = read
        now.productId = nil
        now.revision = 4
        #expect(unanswered.accounted(read, for: now).productId == nil)
        #expect(read.forgotten(asIn: now).productId == nil && read.forgotten(asIn: read).productId == jug)
    }

    @Test func copyLookTakesItWhenTickedAndOnlyForSavedHolds() async {
        let panel = await Panel.open([
            Panel.hold(productId: jug), Panel.hold(Panel.second, x: 0.2, productId: crimp),
        ])
        let model = panel.model, session = panel.session
        session.choose(.copy)
        session.copiedHoldId = id
        session.copyLook(at: Panel.second)
        #expect(model.holds.first { $0.id == Panel.second }?.productId == crimp)
        session.copiedParts = [.product]
        session.copyLook(at: Panel.second)
        #expect(model.holds.first { $0.id == Panel.second }?.productId == jug)
        var added = EditedHold(x: 0.5, y: 0.5)
        added.take([.product], of: model.holds[0])
        #expect(added.productId == nil)
        var saved = EditedHold(Panel.hold(productId: crimp))
        saved.take([.product], of: added)
        #expect(saved.productId == crimp)
    }

    /// An instance that does not say its pocket holes knows no products for the app.
    @Test func anOlderInstanceIsSentNone() async throws {
        let json = """
            [{"id": "\(id.uuidString)", "x": 0.5, "y": 0.5, "radius": 0.05, "color": "blue", "hasProposedColor": false,
              "category": "Hand", "isOnKickboard": false, "needsReview": false, "isVirtual": false, "revision": 3,
              "productId": "\(jug.uuidString)"},
             {"id": "\(Panel.second.uuidString)", "x": 0.2, "y": 0.5, "radius": 0.05, "color": "blue", "hasProposedColor": false,
              "category": "Hand", "isOnKickboard": false, "needsReview": false, "isVirtual": false, "revision": 3}]
            """
        let panel = await Panel.open(try JSONDecoder().decode([PanelHold].self, from: Data(json.utf8)))
        let model = panel.model, session = panel.session
        #expect(!model.takesDirections)
        session.choose(.copy)
        session.copiedParts = [.product]
        session.copiedHoldId = id
        session.copyLook(at: Panel.second)
        #expect(!model.hasChanges)
        model.toggleMarked(id)
        #expect(model.holds.first { $0.id == id }?.productId == jug && model.batch.updated.isEmpty)
    }
}
