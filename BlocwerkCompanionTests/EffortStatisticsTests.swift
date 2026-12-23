import Foundation
import os
import Testing
@testable import Blocwerk

/// Average effort and load under the progression: what is read, when it shows, and the yes to ratings from Apple Health.
@MainActor
struct EffortStatisticsTests {
    private nonisolated static let path = "/api/v1/me/effort-statistics"
    private nonisolated static let putPath = "/api/v1/me/health/ratings-count"

    private nonisolated static func statistics(rated: Int = 2, activities: Int = 3, leftOut: Int = 0) -> String {
        let figures = rated > 0 ? #""averageEffort":6.5,"load":900"# : #""averageEffort":null,"load":null"#
        let periods = [
            #"{"start":"2026-12-07","end":"2026-12-13","label":"07.12","averageEffort":6.5,"load":900,"rated":2,"activities":2}"#,
            #"{"start":"2026-12-14","end":"2026-12-20","label":"14.12","averageEffort":null,"load":null,"rated":0,"activities":1}"#,
        ].joined(separator: ",")
        return #"{"windowDays":90,"groupBy":"Week",\#(figures),"rated":\#(rated),"activities":\#(activities),"#
            + #""healthRatingsLeftOut":\#(leftOut),"periods":[\#(periods)]}"#
    }

    /// An instance with an empty Activity page, whose effort routes `effort` answers.
    private nonisolated static func answer(_ request: URLRequest, effort: (URLRequest) -> (Int, String)) -> (Int, Data) {
        let requested = request.url?.path() ?? ""
        let (status, text): (Int, String) =
            switch requested {
            case path, putPath: effort(request)
            case "/api/v1/me/progression":
                (200, #"{"boulderScore":0,"boulderGrade":null,"trainingScore":0,"windowDays":90,"groupBy":"Week","buckets":[]}"#)
            case "/api/v1/me/activities", "/api/v1/me/activity-grid": (200, "[]")
            default: (404, "")
            }
        return (status, Data(text.utf8))
    }

    private func model(_ effort: @escaping @Sendable (URLRequest) -> (Int, String)) -> (ActivityViewModel, URL) {
        let (session, base) = StubURLProtocol.session { Self.answer($0, effort: effort) }
        return (ActivityViewModel(service: APIActivityService(client: APIClient(baseURL: base, session: session))), base)
    }

    private func requests(_ base: URL, to path: String) -> [URLRequest] {
        StubURLProtocol.recorded(for: base).filter { $0.url?.path() == path }
    }

    @Test func itReadsTheFiguresAndTheirPeriods() async throws {
        let (model, _) = model { _ in (200, Self.statistics()) }
        await model.load()
        let found = try #require(model.effort.statistics)
        #expect(found.averageEffort == 6.5 && found.load == 900 && found.isShown && !model.effort.hasFailed)
        #expect(found.periods.map(\.start.text) == ["2026-12-07", "2026-12-14"])
        #expect(EffortStatisticsSection.ratedText(found) == "2 of 3 rated. The others are left out. Only you see this.")
    }

    @Test func aPeriodWithoutARatingIsAGapNotAZero() async throws {
        let (model, _) = model { _ in (200, Self.statistics()) }
        await model.load()
        let data = EffortChartData(statistics: try #require(model.effort.statistics))
        #expect(data.averagePoints.map(\.value) == [6.5, nil])
        #expect(data.loadPoints.map(\.value) == [900, nil])
        #expect(data.averagePoints[0].tip == "07.12–13.12.2026 — 6.5 (2 of 2 rated)")
        #expect(data.loadPoints[1].tip == "14.12–20.12.2026 — 0 of 1 rated")
        #expect(EffortChartData.averageScale.min == 0 && EffortChartData.averageScale.max == 10)
        #expect(data.loadScale.ticks.map(\.label) == ["0", "450", "900"])
    }

    @Test func itShowsOnlyWithActivitiesAndSomethingRatedOrWaiting() async {
        let cases = [(0, 0, 0, false), (0, 3, 0, false), (0, 3, 1, true), (1, 3, 0, true)]
        for (rated, activities, leftOut, shown) in cases {
            let (model, _) = model { _ in (200, Self.statistics(rated: rated, activities: activities, leftOut: leftOut)) }
            await model.load()
            #expect(model.effort.statistics?.isShown == shown)
        }
    }

    @Test func anInstanceWithoutTheRouteShowsNothingAndLeavesThePageAsItIs() async throws {
        let (model, base) = model { _ in (404, "") }
        await model.load()
        #expect(model.effort.statistics == nil && !model.effort.hasFailed)
        let content = try #require(model.content)
        #expect(content.progression.windowDays == 90 && content.activities.isEmpty && model.notice == nil)
        #expect(requests(base, to: Self.putPath).isEmpty)
    }

    /// The instance is updated while the app is on the phone: the next load shows it, a 404 is not remembered.
    @Test func itAppearsOnceTheInstanceHasTheRoute() async {
        let isUpdated = OSAllocatedUnfairLock(initialState: false)
        let (model, _) = model { _ in isUpdated.withLock { $0 } ? (200, Self.statistics()) : (404, "") }
        await model.load()
        #expect(model.effort.statistics == nil)
        isUpdated.withLock { $0 = true }
        await model.load()
        #expect(model.effort.statistics?.isShown == true)
    }

    @Test func aFailedReadSaysSoAndKeepsThePage() async {
        let (model, _) = model { _ in (500, "") }
        await model.load()
        #expect(model.effort.hasFailed && model.effort.statistics == nil)
        #expect(model.content != nil && model.notice == nil)
    }

    @Test func itIsReadAgainWhenTheProgressionChanges() async {
        let (model, base) = model { _ in (200, Self.statistics()) }
        await model.load()
        await model.setProgression(windowDays: 30)
        #expect(requests(base, to: Self.path).count == 2)
    }

    @Test func ratingsFromHealthAreCountedOnlyAfterTheTap() async throws {
        let (model, base) = model { _ in (200, Self.statistics(leftOut: 2)) }
        await model.load()
        #expect(requests(base, to: Self.putPath).isEmpty)
        await model.effort.countHealthRatings()
        let put = try #require(requests(base, to: Self.putPath).first)
        #expect(put.httpMethod == "PUT")
        #expect(put.httpBody.map { String(decoding: $0, as: UTF8.self) } == #"{"enabled":true}"#)
        #expect(requests(base, to: Self.path).count == 2 && !model.effort.saveFailed)
    }

    @Test func aYesThatIsNotTakenSaysSoUnlessHealthWasSwitchedOff() async {
        for (status, failed, reads) in [(409, false, 2), (500, true, 1)] {
            let (model, base) = model { $0.httpMethod == "PUT" ? (status, "") : (200, Self.statistics(leftOut: 1)) }
            await model.load()
            await model.effort.countHealthRatings()
            #expect(model.effort.saveFailed == failed)
            #expect(requests(base, to: Self.path).count == reads)
        }
    }

    @Test func theQuestionCountsOneAndMany() {
        #expect(EffortRatingsQuestion.question(1).hasPrefix("1 rating is from Apple Health and not counted."))
        #expect(EffortRatingsQuestion.question(3).hasPrefix("3 ratings are from Apple Health"))
    }
}
