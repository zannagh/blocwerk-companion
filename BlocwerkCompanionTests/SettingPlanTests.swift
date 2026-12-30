import Foundation
import Testing
@testable import Blocwerk

/// A gym's setting plan: what the instance sends, the routes of a change, and who is shown what.
@MainActor
struct SettingPlanTests {
    private nonisolated static let gym = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000a001")!
    private nonisolated static let slab = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000e001")!
    private nonisolated static let cave = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000e002")!
    private nonisolated static let path = "/api/v1/gyms/6b1b0c2e-1111-4a6f-9c11-00000000a001/setting-plan"

    private nonisolated static func plan(runs: Bool = true, zone: String? = "Europe/Berlin") -> String {
        """
        {"timeZoneId":\(zone.map { "\"\($0)\"" } ?? "null"),"usualFinishBy":"18:00:00","runs":\(runs),"today":"2026-12-26",
        "sections":[
        {"sectionId":"\(cave)","name":"Cave","day":null,"ownFinishBy":null,"finishBy":"18:00:00","resetToday":0,"boulders":11,
        "suggestion":{"day":"2027-01-07","weeks":6}},
        {"sectionId":"\(slab)","name":"Slab","day":"2027-01-02","ownFinishBy":"16:30:00","finishBy":"16:30:00","resetToday":0,
        "boulders":14,"suggestion":null}]}
        """
    }

    private func service(_ answer: @escaping @Sendable (URLRequest) -> (Int, String)) -> (APIGymService, URL) {
        let (session, base) = StubURLProtocol.session { request in
            let (status, text) = answer(request)
            return (status, Data(text.utf8))
        }
        return (APIGymService(client: APIClient(baseURL: base, session: session)), base)
    }

    private func json(_ request: URLRequest?) throws -> [String: Any] {
        try #require(try JSONSerialization.jsonObject(with: request?.httpBody ?? Data()) as? [String: Any])
    }

    private func asked(_ base: URL) -> [String] {
        StubURLProtocol.recorded(for: base).map { "\($0.httpMethod ?? "") \($0.url?.path() ?? "")" }
    }

    @Test func thePlanIsReadWithItsTimes() async throws {
        let (service, base) = service { _ in (200, Self.plan()) }
        let plan = try #require(try await service.settingPlan(of: Self.gym))
        #expect(asked(base) == ["GET \(Self.path)"])
        #expect(plan.runs && plan.usualFinishBy == ClockTime(hour: 18, minute: 0))
        #expect(plan.section(Self.slab)?.ownFinishBy == ClockTime(hour: 16, minute: 30))
        #expect(plan.section(Self.cave)?.suggestion == ResetSuggestion(day: CalendarDay(year: 2027, month: 1, day: 7), weeks: 6))
        #expect(plan.coming.map(\.name) == ["Slab"])
    }

    @Test func anInstanceWithoutThePlanHasNone() async throws {
        let (service, _) = service { _ in (404, "") }
        #expect(try await service.settingPlan(of: Self.gym) == nil)
        let model = SettingPlanModel(gymId: Self.gym, service: service)
        await model.load()
        #expect(model.isMissing && model.plan == nil && model.readError == nil)
    }

    @Test func whoDoesNotRunTheGymIsOfferedNoChange() async {
        let (service, _) = service { _ in (200, Self.plan(runs: false)) }
        let model = SettingPlanModel(gymId: Self.gym, service: service)
        await model.load()
        #expect(model.isMissing && model.plan == nil)
    }

    @Test func aDateKeepsTheGymsZoneUnsent() async throws {
        let (service, base) = service { request in
            (200, request.httpMethod == "PUT" ? #"{"needsNewDay":[]}"# : Self.plan())
        }
        let model = SettingPlanModel(gymId: Self.gym, service: service, deviceZone: "Asia/Tokyo")
        await model.load()
        #expect(model.zone == "Europe/Berlin")
        let day = CalendarDay(year: 2027, month: 1, day: 9)
        #expect(await model.set([Self.cave], on: day, finishBy: nil, at: .section(Self.cave)))
        let sent = StubURLProtocol.recorded(for: base).first { $0.httpMethod == "PUT" }
        let body = try json(sent)
        #expect(body["day"] as? String == "2027-01-09")
        #expect(body["timeZone"] == nil && body["finishBy"] == nil)
        #expect(body["sectionIds"] as? [String] == [Self.cave.uuidString])
        #expect(model.said == "1 section set to Sat 9 Jan.")
    }

    @Test func aGymWithoutAZoneGetsThisOne() async throws {
        let (service, base) = service { request in
            (200, request.httpMethod == "PUT" ? #"{"needsNewDay":[]}"# : Self.plan(zone: nil))
        }
        let model = SettingPlanModel(gymId: Self.gym, service: service, deviceZone: "Asia/Tokyo")
        await model.load()
        await model.set([Self.cave], on: CalendarDay(year: 2027, month: 1, day: 9), finishBy: ClockTime(hour: 9, minute: 5), at: .several)
        let body = try json(StubURLProtocol.recorded(for: base).first { $0.httpMethod == "PUT" })
        #expect(body["timeZone"] as? String == "Asia/Tokyo" && body["finishBy"] as? String == "09:05:00")
    }

    @Test func aChosenZoneSaysWhichDatesItTookOff() async throws {
        let (service, base) = service { request in
            (200, request.httpMethod == "PUT" ? #"{"needsNewDay":["\#(Self.slab)"]}"# : Self.plan())
        }
        let model = SettingPlanModel(gymId: Self.gym, service: service)
        await model.load()
        model.pick(zone: "Pacific/Auckland")
        model.tick(Self.cave, true)
        model.pick(severalDay: CalendarDay(year: 2027, month: 1, day: 9))
        await model.setTicked()
        let body = try json(StubURLProtocol.recorded(for: base).first { $0.httpMethod == "PUT" })
        #expect(body["timeZone"] as? String == "Pacific/Auckland")
        #expect(model.ticked.isEmpty)
        #expect(model.said?.hasSuffix("it was taken off: Slab. Pick a new day there.") == true)
    }

    @Test func takingOffAndTheUsualTimeGoToTheirRoutes() async throws {
        let (service, base) = service { request in
            request.httpMethod == "GET" ? (200, Self.plan()) : (204, "")
        }
        let model = SettingPlanModel(gymId: Self.gym, service: service)
        await model.clear(Self.slab)
        #expect(model.said == "The date is taken off.")
        await model.saveUsualFinish(ClockTime(hour: 17, minute: 30))
        let changes = StubURLProtocol.recorded(for: base).filter { $0.httpMethod != "GET" }
        #expect(changes.map { "\($0.httpMethod ?? "") \($0.url?.path() ?? "")" }
            == ["POST \(Self.path)/clear", "PUT \(Self.path)/usual-finish"])
        #expect(try json(changes.last)["finishBy"] as? String == "17:30:00")
    }

    @Test func aRefusalIsSaidWhereItWasAsked() async {
        let (service, _) = service { request in
            request.httpMethod == "GET" ? (200, Self.plan()) : (400, #"{"message":"Pick a day after today."}"#)
        }
        let model = SettingPlanModel(gymId: Self.gym, service: service)
        await model.load()
        model.tick(Self.cave, true)
        model.pick(severalDay: CalendarDay(year: 2027, month: 1, day: 9))
        await model.setTicked()
        #expect(model.error == "Pick a day after today." && model.errorAt == .several)
        #expect(model.ticked == [Self.cave] && model.said == nil)
    }

    @Test func theSoonestComeFirstAndTodayLeads() throws {
        let today = CalendarDay(year: 2026, month: 12, day: 26)
        let six = ClockTime(hour: 18, minute: 0)
        let sections = [
            SectionPlan(sectionId: UUID(), name: "Later", day: today.adding(days: 9), finishBy: six),
            SectionPlan(sectionId: UUID(), name: "None", finishBy: six),
            SectionPlan(sectionId: UUID(), name: "Soon", day: today.adding(days: 2), finishBy: six),
            SectionPlan(sectionId: UUID(), name: "Today", finishBy: six, resetToday: 4),
        ]
        let plan = GymSettingPlan(usualFinishBy: six, runs: false, today: today, sections: sections)
        #expect(plan.coming.map(\.name) == ["Today", "Soon", "Later"])
        #expect(GymPlanCard.when(plan.coming[0]) == "Today")
        #expect(GymPlanCard.what(plan.coming[0]) == "Being set, new boulders usually from 6 pm")
        #expect(GymPlanCard.what(plan.coming[1]) == "New boulders usually from 6 pm")
    }

    @Test func theWordsAreTheWebPages() {
        let day = CalendarDay(year: 2027, month: 1, day: 14)
        #expect(SettingPlanWords.newOn(day) == "New boulders on 14 January")
        #expect(SettingPlanWords.day(day) == "Thu 14 Jan")
        #expect(ClockTime(hour: 18, minute: 30).said == "6:30 pm")
        #expect(ClockTime("07:00:00")?.said == "7 am")
        #expect(ClockTime("25:00") == nil)
    }

    @Test func aPickedDateIsSavedOnlyWhereItDiffers() {
        let section = SectionPlan(
            sectionId: Self.slab, name: "Slab", day: CalendarDay(year: 2027, month: 1, day: 2), finishBy: ClockTime(hour: 18, minute: 0))
        var draft = SettingPlanDraft(section)
        #expect(!draft.differs(from: section))
        draft.finishBy = ClockTime(hour: 16, minute: 0)
        #expect(draft.differs(from: section))
    }
}
