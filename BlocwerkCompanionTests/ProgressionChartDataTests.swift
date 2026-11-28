import Testing
@testable import Blocwerk

struct ProgressionChartDataTests {
    private func bucket(_ day: Int, boulder: Double?, grade: String? = nil, training: Double? = nil, volume: Double = 0) -> ProgressionBucket {
        ProgressionBucket(
            start: CalendarDay(year: 2026, month: 11, day: day), end: CalendarDay(year: 2026, month: 11, day: day + 6),
            label: "\(day).11", boulderScore: boulder, boulderGrade: grade, trainingScore: training, volumeMinutes: volume)
    }

    private func data(_ buckets: [ProgressionBucket], score: Double = 6830, groupBy: String = "Week") -> ProgressionChartData {
        ProgressionChartData(progression: Progression(
            boulderScore: score, boulderGrade: "6C+", trainingScore: 0, windowDays: 60, groupBy: groupBy, buckets: buckets))
    }

    @Test func tooltipsNameTheRangeAndTheValue() {
        let chart = data([bucket(2, boulder: 6830, grade: "6C+", volume: 95), bucket(9, boulder: nil)])
        #expect(chart.boulderPoints[0].tip == "02.11–08.11.2026 — 6830 / 6C+")
        #expect(chart.boulderPoints[1].tip == "09.11–15.11.2026 — no sends")
        #expect(chart.boulderPoints[1].value == nil)
        #expect(chart.volumePoints[0].tip == "02.11–08.11.2026 — 1h 35m")
        #expect(chart.trainingPoints[0].tip.hasSuffix("no training"))
        #expect(data([bucket(2, boulder: 1)], groupBy: "Day").boulderPoints[0].tip.hasPrefix("02.11.2026"))
        #expect(data([bucket(2, boulder: 1)], groupBy: "Month").boulderPoints[0].tip.hasPrefix("Nov 2026"))
    }

    @Test func theBoulderAxisCentresOnTheRatingAndKeepsTheData() {
        let chart = data([bucket(2, boulder: 6330), bucket(9, boulder: 7170)])
        let scale = chart.boulderScale
        #expect(scale.min < 6330)
        #expect(scale.max > 7170)
        #expect(scale.ticks.contains { $0.label == "6C" })
        #expect(scale.ticks.map(\.value) == scale.ticks.map(\.value).sorted())
    }

    @Test func zoomingAddsGrades() {
        var chart = data([bucket(2, boulder: 6830)])
        let narrow = chart.boulderScale.ticks.count
        chart.gradeSpan = 12
        #expect(chart.boulderScale.ticks.count > narrow)
    }

    @Test func numericAxesRunFromZeroToTheMaximum() {
        let chart = data([bucket(2, boulder: nil, training: 40, volume: 60), bucket(9, boulder: nil, training: 80, volume: 120)])
        #expect(chart.trainingScale.ticks.map(\.label) == ["0", "40", "80"])
        #expect(chart.volumeScale.ticks.map(\.label) == ["0m", "1h 0m", "2h 0m"])
        #expect(data([]).volumeScale == .empty)
    }

    @Test func aGapSplitsTheLineIntoRuns() {
        let points = [1.0, 2, nil, 4, 5].enumerated().map { ChartPoint(index: $0.offset, value: $0.element, tip: "", label: "") }
        #expect(TrendLine.runs(of: points).map(\.run) == [0, 0, 1, 1])
    }

    @Test func theTrendNeedsFourValuesAndSmoothsThem() throws {
        let few = (0..<3).map { ChartPoint(index: $0, value: Double($0), tip: "", label: "") }
        #expect(TrendLine.points(for: few) == nil)
        let many = [0.0, 10, 0, 10, 0, 10].enumerated().map { ChartPoint(index: $0.offset, value: $0.element, tip: "", label: "") }
        let trend = try #require(TrendLine.points(for: many))
        #expect(trend.count == 6)
        #expect(trend.compactMap(\.value).allSatisfy { $0 > 0 && $0 < 10 })
    }

    @Test func axisLabelsSpreadOverTheBuckets() {
        #expect(TrendLine.axisIndices(count: 10) == [0, 2, 5, 7, 9])
        #expect(TrendLine.axisIndices(count: 3) == [0, 1, 2])
        #expect(TrendLine.axisIndices(count: 1) == [0])
    }

    @Test func wordsMatchTheWebPage() {
        #expect(ActivityFormat.minutes(45) == "45m")
        #expect(ActivityFormat.minutes(95) == "1h 35m")
        #expect(ActivityFormat.weight(0) == "")
        #expect(ActivityFormat.weight(2.5) == " +\(2.5.formatted(.number.precision(.fractionLength(0...1)))) kg")
        #expect(ActivityFormat.total(seconds: 125) == "2m 5s")
        #expect(ActivityFormat.clock(7.34) == "7.3s")
        #expect(ActivityFormat.clock(75.2) == "1:15.2")
        let summary = ActivitySummary(
            id: .init(), date: CalendarDay(year: 2026, month: 11, day: 28), startedAt: .now, durationMinutes: 60,
            boulderCount: 1, hangboardCount: 2, pullupCount: 1, wallName: "Home")
        #expect(ActivityFormat.meta(of: summary) == "1 boulder · 2 hangboard · 1 pull-up · Home")
        #expect(ActivityFormat.rowDate(summary.date, withYear: true) == "Sat, 28 Nov 2026")
    }
}
