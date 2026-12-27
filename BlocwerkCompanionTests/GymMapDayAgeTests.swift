import Foundation
import Testing
@testable import Blocwerk

/// On the gym as it was on a past day, ages count from that day and only what hung then dates a section.
@MainActor
struct GymMapDayAgeTests {
    private typealias Samples = GymMapSamples

    private static let thatDay = CalendarDay(year: 2026, month: 12, day: 20)

    private func hung(_ setOn: CalendarDay?) -> GymDayBoulder {
        GymDayBoulder(
            id: UUID(), name: "B", grade: "6A", holdColor: "red", setOn: setOn, place: nil, isGone: false)
    }

    /// The Cave of the samples (set 9 days before the 23rd) with two boulders that hung on the 20th.
    private func modelOnThatDay() -> GymMapModel {
        let model = GymMapModel(gymId: Samples.gym, service: FixtureGymService())
        model.sections = Samples.sections
        model.day = GymDay(day: Self.thatDay, sections: [
            GymDaySection(id: Samples.cave, name: "Cave", boulders: [
                hung(Self.thatDay.adding(days: -2)), hung(Self.thatDay.adding(days: -10)),
            ]),
        ])
        return model
    }

    @Test func agesCountFromTheDayAndNotFromToday() {
        let model = modelOnThatDay()
        #expect(model.asOf == Self.thatDay)
        let counted = model.day?.sections(from: Samples.sections)[1]
        #expect(counted.map { model.meta($0) } == "2 boulders · Set 2 days before")
        #expect(model.age(of: Samples.sections[1]) == .fresh)
    }

    @Test func onAPastDayTheWordsSpeakFromThatDay() {
        #expect(GymMapAge.setAgo(0, onPastDay: true) == "Set that day")
        #expect(GymMapAge.setAgo(1, onPastDay: true) == "Set 1 day before")
        #expect(GymMapAge.setAgo(20, onPastDay: true) == "Set 3 weeks before")
        #expect(GymMapAge.setAgo(1) == "Set yesterday")
    }

    @Test func theLastSetIsThatOfTheBouldersThatHungThatDay() {
        let model = modelOnThatDay()
        // The section's own latest set is the 14th; the boulders that hung on the 20th were set the 18th and the 10th.
        #expect(model.lastSet(of: Samples.sections[1]) == Self.thatDay.adding(days: -2))
        #expect(model.lastSet(of: Samples.sections[2]) == nil, "nothing hung in the Slab that day")
        #expect(model.age(of: Samples.sections[2]) == .undated)
    }

    @Test func withoutADayTheSectionsOwnDateAndTodayCount() {
        let model = GymMapModel(gymId: Samples.gym, service: FixtureGymService())
        model.sections = Samples.sections
        #expect(model.asOf == .today())
        #expect(model.lastSet(of: Samples.sections[1]) == Samples.sections[1].lastSet)
        #expect(model.meta(Samples.sections[1], today: Samples.today) == "3 boulders · Set 9 days ago")
    }
}
