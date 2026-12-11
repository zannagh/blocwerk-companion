import Foundation
import Testing
@testable import Blocwerk

/// When a demo that could not be loaded is asked again by itself, and how long the demo ask may take.
struct DemoRetryTests {
    @Test func theWaitDoublesUpToAMinute() {
        let waits = (1...9).map { DemoRetry.delay(afterFailures: $0) }
        #expect(waits == [2, 4, 8, 16, 32, 60, 60, 60, 60].map { Duration.seconds($0) })
        #expect(DemoRetry.delay(afterFailures: 0) == .seconds(2))
        #expect(DemoRetry.delay(afterFailures: 1_000) == .seconds(60))
    }

    @Test func onlyANetworkComingBackAsksAgain() {
        #expect(DemoRetry.networkReturned(from: ScanNetwork.none, to: .wifi))
        #expect(DemoRetry.networkReturned(from: ScanNetwork.none, to: .cellular))
        #expect(!DemoRetry.networkReturned(from: nil, to: .wifi))
        #expect(!DemoRetry.networkReturned(from: .wifi, to: .cellular))
        #expect(!DemoRetry.networkReturned(from: .wifi, to: ScanNetwork.none))
        #expect(!DemoRetry.networkReturned(from: ScanNetwork.none, to: ScanNetwork.none))
    }

    @Test func theDemoAskGivesUpLongBeforeTheSystemMinute() {
        #expect(DemoAPI.session.configuration.timeoutIntervalForRequest == DemoAPI.requestTimeout)
        #expect((10...15).contains(DemoAPI.requestTimeout))
        #expect(DemoAPI(instance: URL(string: "https://demo.test")!).client.session === DemoAPI.session)
    }
}
