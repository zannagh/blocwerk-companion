import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct WallListModelTests {
    @Test func loadsTheCards() async {
        let model = WallListModel()
        await model.load(from: FixtureWallDataSource())
        guard case .loaded(let walls) = model.state else {
            Issue.record("not loaded: \(model.state)")
            return
        }
        #expect(walls.walls.count == 10)
        #expect(walls.savedAt == nil)
    }

    @Test func saysWhyWithoutAnInstance() async {
        let model = WallListModel()
        await model.load(from: nil)
        #expect(model.state == .failed("Sign in to see your walls."))
    }

    @Test func explainsARefusal() async {
        let model = WallListModel()
        await model.load(from: RefusingWallSource(error: WallDataError.unauthorized))
        #expect(model.state == .failed(WallDataError.unauthorized.errorDescription!))
    }

    @Test func retryStartsFromLoading() async {
        let model = WallListModel()
        await model.load(from: RefusingWallSource(error: URLError(.notConnectedToInternet)))
        #expect(model.state != .loading)
        await model.load(from: FixtureWallDataSource())
        if case .loaded = model.state {
        } else {
            Issue.record("retry did not load")
        }
    }

    @Test func anotherInstanceStartsFromLoading() async {
        let model = WallListModel()
        await model.load(from: FixtureWallDataSource())
        let other = RefusingWallSource(error: WallDataError.unauthorized, cacheIdentity: "other")
        await model.load(from: other)
        #expect(model.state == .failed(WallDataError.unauthorized.errorDescription!))
    }
}
