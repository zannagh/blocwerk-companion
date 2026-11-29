import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct WallCardsTests {
    private func entry(_ name: String, score: Int, hardest: Int, minutes: Int) -> WallLeaderboardEntry {
        WallLeaderboardEntry(
            userId: UUID(), name: name, avatarUrl: nil, hardestSendGrade: nil, hardestSendScore: hardest, score: score,
            volumeMinutes: minutes)
    }

    @Test func theLeaderboardSortsAndWordsVolumeAsTheWeb() {
        let entries = [entry("bea", score: 5, hardest: 900, minutes: 0), entry("Al", score: 9, hardest: 100, minutes: 90)]
        #expect(WallLeaderboardSort.score.sorted(entries).map(\.name) == ["Al", "bea"])
        #expect(WallLeaderboardSort.hardestSend.sorted(entries).map(\.name) == ["bea", "Al"])
        #expect(WallLeaderboardSort.name.sorted(entries).map(\.name) == ["Al", "bea"])
        #expect(entries.map(\.volumeText) == ["0 min", "1.5 h"])
        #expect(entry("x", score: 0, hardest: 0, minutes: 45).volumeText == "45 min")
        #expect(entry("x", score: 0, hardest: 0, minutes: 120).volumeText == "2 h")
    }

    @Test func theLookOverBannerSaysWhatTheWebSays() {
        let open = WallLookOver(pending: true, openFindings: 1, canLookOver: true, bouldersMarked: 1, moreBoulders: 2, missingHolds: 1)
        #expect(open.headline == "This wall was updated. 1 finding is waiting for a look-over.")
        #expect(open.hint == "Holds the update was unsure about, which nobody has checked yet. 1 boulder is marked for review; 2 more use a hold the update was unsure about. 1 hold was not found on the new photos and is not drawn on the wall.")
        let done = WallLookOver(pending: true, openFindings: 0, canLookOver: true, bouldersMarked: 0, moreBoulders: 0, missingHolds: 0)
        #expect(done.headline == "This wall was updated. Nothing is open any more." && done.hint.hasPrefix("Every finding"))
    }

    @Test func aMissingBucketBreaksTheLine() {
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let buckets = [0, 1, 3, 4].map { index in
            WallTemperatureBucket(
                bucketStart: start.addingTimeInterval(Double(index) * 600), averageCelsius: 18, minCelsius: 17,
                maxCelsius: 19, sampleCount: 3)
        }
        let reading = WallTemperature(
            latestCelsius: 18, latestAt: start, range: "24h", from: start, to: start, bucketSeconds: 600, buckets: buckets)
        #expect(WallTemperatureChart(reading: reading).runs.map(\.count) == [2, 2])
    }

    @Test func theCardsUseTheDeviceRoutes() async throws {
        let wall = WallFixtureIDs.wide
        let (session, base) = StubURLProtocol.session { request in
            switch request.url?.path().split(separator: "/").last ?? "" {
            case "leaderboard": return (200, Data("[]".utf8))
            case "temperature": return (200, Data(#"{"latestCelsius":null,"latestAt":null,"range":"7d","from":null,"to":"2026-11-28T10:00:00Z","bucketSeconds":3600,"buckets":[]}"#.utf8))
            default: return (200, Data(#"{"pending":false,"pendingSince":null,"generation":3,"openFindings":0,"totalFindings":0,"completedAt":null,"completedBy":null,"canLookOver":false,"bouldersMarked":0,"moreBoulders":0,"missingHolds":0}"#.utf8))
            }
        }
        let cards = HTTPWallCardsService(client: APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_test"), session: session))
        #expect(try await cards.leaderboard(wall).isEmpty)
        #expect(try await cards.temperature(wall, range: .week).range == "7d")
        #expect(try await !cards.lookOver(wall).pending)
        let urls = StubURLProtocol.recorded(for: base).compactMap(\.url)
        let prefix = "/api/v1/walls/\(WallPaths.id(wall))/"
        #expect(urls.map { $0.path() } == [prefix + "leaderboard", prefix + "temperature", prefix + "look-over"])
        #expect(urls[1].query() == "range=7d")
    }
}
