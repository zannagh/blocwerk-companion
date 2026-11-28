import Foundation
import Testing
@testable import Blocwerk

struct ActivityDecodingTests {
    @Test func decodesTheProgression() throws {
        let json = """
        {"boulderScore":6830.5,"boulderGrade":"6C+","trainingScore":58,"windowDays":60,"groupBy":"Week","buckets":[
        {"start":"2026-11-02","end":"2026-11-08","label":"08.11","boulderScore":null,"boulderGrade":null,"trainingScore":null,"volumeMinutes":95}]}
        """
        let progression = try DocumentDecoder.decode(Progression.self, from: Data(json.utf8))
        #expect(progression.boulderGrade == "6C+")
        #expect(progression.buckets.first?.start == CalendarDay(year: 2026, month: 11, day: 2))
        #expect(progression.buckets.first?.boulderScore == nil)
        #expect(progression.buckets.first?.volumeMinutes == 95)
    }

    @Test func decodesAnActivityWithOffsetDates() throws {
        let json = """
        [{"id":"6b1b0c2e-1111-4a6f-9c11-000000000001","date":"2026-11-28","startedAt":"2026-11-28T17:05:30.1234567+00:00",
        "durationMinutes":95,"boulderCount":9,"hangboardCount":1,"pullupCount":0,"wallName":null}]
        """
        let activities = try DocumentDecoder.decode([ActivitySummary].self, from: Data(json.utf8))
        #expect(activities.first?.date.text == "2026-11-28")
        #expect(activities.first?.wallName == nil)
        #expect(activities.first?.startedAt.timeIntervalSince1970 ?? 0 > 1_700_000_000)
    }

    @Test func decodesTheDetailWithTraining() throws {
        let json = """
        {"id":"6b1b0c2e-1111-4a6f-9c11-000000000001","startedAt":"2026-11-28T17:05:30+00:00","durationMinutes":70,
        "durationIsManual":true,
        "boulders":[{"boulderName":"Slab","grade":"6B","bestResult":"Flash","attemptCount":1}],
        "hangboard":[{"id":"6b1b0c2e-1111-4a6f-9c11-000000000010","edgeSizeMm":20,"additionalWeightKg":5,"durationSeconds":42.5,"sets":6,"timestamp":"2026-11-28T17:30:00+00:00","notes":null}],
        "pullups":[{"id":"6b1b0c2e-1111-4a6f-9c11-000000000011","repetitions":24,"additionalWeightKg":0,"sets":4,"timestamp":"2026-11-28T17:40:00+00:00","notes":"x"}],
        "wallName":"Home Wall"}
        """
        let detail = try DocumentDecoder.decode(ActivityDetail.self, from: Data(json.utf8))
        #expect(detail.durationIsManual)
        #expect(detail.boulders.first?.bestResult == "Flash")
        #expect(detail.hangboard.first?.durationSeconds == 42.5)
        #expect(detail.pullups.first?.notes == "x")
        #expect(!detail.isEmpty)
    }

    @Test func aBadDateIsADecodingError() {
        #expect(throws: DecodingError.self) {
            _ = try DocumentDecoder.decode(DayActivity.self, from: Data(#"{"date":"soon","intensity":1}"#.utf8))
        }
    }

    @Test func calendarDaysCountWeekdaysAndAddDays() {
        let day = CalendarDay(year: 2026, month: 1, day: 1)
        #expect(day.weekday == 4)  // a Thursday
        #expect(day.adding(days: -4) == CalendarDay(year: 2025, month: 12, day: 28))
        #expect(CalendarDay("2026-02-30T00:00") == CalendarDay(year: 2026, month: 2, day: 30))
        #expect(CalendarDay("nope") == nil)
    }
}
