import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct WallListModelTests {
    private struct Refusing: WallDataSource {
        let error: any Error
        func wallSummaries() async throws -> [WallSummary] { throw error }
        func wall(_ id: UUID) async throws -> WallData { throw error }
        func image(wallId: UUID, sha: String, width: Int) async throws -> Data { throw error }
    }

    @Test func loadsTheCards() async {
        let model = WallListModel()
        await model.load(from: FixtureWallDataSource())
        guard case .loaded(let walls) = model.state else {
            Issue.record("not loaded: \(model.state)")
            return
        }
        #expect(walls.count == 10)
    }

    @Test func saysWhyWithoutAnInstance() async {
        let model = WallListModel()
        await model.load(from: nil)
        #expect(model.state == .failed("Set the address of your Blocwerk instance first."))
    }

    @Test func explainsARefusal() async {
        let model = WallListModel()
        await model.load(from: Refusing(error: WallDataError.unauthorized))
        #expect(model.state == .failed(WallDataError.unauthorized.errorDescription!))
    }

    @Test func retryStartsFromLoading() async {
        let model = WallListModel()
        await model.load(from: Refusing(error: URLError(.notConnectedToInternet)))
        #expect(model.state != .loading)
        await model.load(from: FixtureWallDataSource())
        if case .loaded = model.state {
        } else {
            Issue.record("retry did not load")
        }
    }
}
