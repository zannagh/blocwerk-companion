import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct LinkedHoldWinnerTests {
    private let wide = WallFixtureIDs.wide

    @Test func choosingAPanelStoresItAndTheDefaultClearsIt() async throws {
        let stub = StubWallAdminService(source: FixtureWallDataSource())
        let model = LinkedHoldWinnerModel(wallId: wide)
        await model.load(stub)
        let setting = try #require(model.setting)
        #expect(setting.panels.count == 2 && setting.chosen == nil && !setting.isStored)

        let second = setting.panels[1].cell
        await model.choose(second, stub)
        #expect(model.setting?.chosen == second && model.isSaved && model.failure == nil)

        await model.choose(nil, stub)
        #expect(model.setting?.chosen == nil && model.setting?.isStored == false)
    }

    @Test func aRefusedChoiceSaysWhyAndShowsWhatIsStored() async throws {
        let stub = StubWallAdminService(source: FixtureWallDataSource())
        let model = LinkedHoldWinnerModel(wallId: wide)
        await model.load(stub)
        await model.choose(.init(col: 9, row: 9), stub)
        #expect(model.failure == "That panel is not part of this wall.")
        #expect(!model.isSaved && model.setting?.chosen == nil)
    }

    @Test func anInstanceWithoutTheRouteSaysSo() async {
        let model = LinkedHoldWinnerModel(wallId: wide)
        await model.load(nil)
        #expect(model.failure == "Sign in to change this wall.")
        #expect(LinkedHoldWinnerModel.message(WallAdminError.notAvailable, loading: true).contains("does not let the app"))
    }
}
