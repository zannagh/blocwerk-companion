import Foundation
import Testing
@testable import Blocwerk

/// What the Add tool gives a new hold, and the sizes the sliders offer.
@MainActor
struct HoldNewLookTests {
    @Test func theSizesGoFromThreeToEightyPerMille() {
        #expect(EditedHold.sizes == 0.003...0.08)
        #expect(EditedHold.sizes.contains(NewHoldLook().radius))
    }

    @Test func itStartsAsTheWebsAddToolDoes() async throws {
        let model = await HoldBaseInstance().model()
        let session = HoldEditorSession(model: model, tools: nil)
        session.choose(.add)
        session.tap(nil, at: CGPoint(x: 0.9, y: 0.9))
        let added = try #require(model.batch.added.first)
        #expect(added.category == "Hand" && added.radius == 0.02 && added.color == nil)
        #expect(added.material == "PU" && !added.isOnKickboard && added.handType == nil)
    }

    @Test func whatIsChosenIsSent() async throws {
        let model = await HoldBaseInstance().model()
        let session = HoldEditorSession(model: model, tools: nil)
        session.newHold.category = "Foot"
        session.newHold.radius = 0.003
        session.newHold.isOnKickboard = true
        session.newHold.make(of: "Wood")
        #expect(session.newHold.color == "wood-medium")
        session.newHold.paint("wood-light")
        session.choose(.add)
        session.tap(nil, at: CGPoint(x: 0.9, y: 0.9))
        let added = try #require(model.batch.added.first)
        #expect(added.category == "Foot" && added.radius == 0.003 && added.isOnKickboard)
        #expect(added.color == "wood-light" && added.material == "Wood")
        #expect(model.selected?.colorStillProposed == false)
    }

    @Test func colourAndMaterialGoByTheRulesOfAHold() {
        var look = NewHoldLook()
        look.paint("wood-dark")
        #expect(look.material == "Wood")
        look.paint("blue")
        #expect(look.color == "blue" && look.material == nil)
        look.make(of: "Wood")
        look.make(of: "PE")
        #expect(look.color == nil && look.material == "PE")
    }
}
