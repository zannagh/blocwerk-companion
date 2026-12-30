import Foundation
import Testing
@testable import Blocwerk

/// Where the pages of a gym, a section and a boulder take their date from.
@MainActor
struct SettingPlanPagesTests {
    private nonisolated static let gym = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000a001")!
    private nonisolated static let slab = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000e001")!
    private nonisolated static let boulder = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000f001")!

    private nonisolated static let plan = """
        {"timeZoneId":"Europe/Berlin","usualFinishBy":"18:00:00","runs":true,"today":"2026-12-26","sections":[
        {"sectionId":"\(slab)","name":"Slab","day":"2027-01-02","finishBy":"18:00:00","resetToday":0,"boulders":14}]}
        """

    private nonisolated static func section(closed: Bool = false) -> String {
        #"{"id":"\#(slab)","name":"Slab","isClosed":\#(closed),"hasArchive":false,"boulders":[]}"#
    }

    private func service(
        closed: Bool = false, plan: @escaping @Sendable () -> (Int, String) = { (200, SettingPlanPagesTests.plan) }
    ) -> (APIGymService, URL) {
        let (session, base) = StubURLProtocol.session { request in
            let path = request.url!.path()
            let (status, text) = path.hasSuffix("/setting-plan") ? plan()
                : path.hasSuffix("/boulders") ? (200, Self.section(closed: closed)) : (404, "")
            return (status, Data(text.utf8))
        }
        return (APIGymService(client: APIClient(baseURL: base, session: session)), base)
    }

    private func page(_ service: APIGymService, isArchive: Bool = false) -> SectionPageModel {
        SectionPageModel(gymId: Self.gym, sectionId: Self.slab, isArchive: isArchive, service: service)
    }

    @Test func anOpenSectionHasItsDate() async {
        let (service, _) = service()
        let model = page(service)
        await model.load()
        #expect(model.plan?.day == CalendarDay(year: 2027, month: 1, day: 2) && model.runsGym)
    }

    @Test func theArchiveAndAClosedSectionAskForNone() async {
        for (closed, isArchive) in [(false, true), (true, false)] {
            let (service, base) = service(closed: closed)
            let model = page(service, isArchive: isArchive)
            await model.load()
            #expect(model.plan == nil && !model.runsGym)
            #expect(!StubURLProtocol.recorded(for: base).contains { $0.url?.path().hasSuffix("/setting-plan") == true })
        }
    }

    @Test func aPastDayAsksForNone() async throws {
        let (service, base) = service()
        let model = page(service)
        let day = #"{"day":"2026-12-01","sections":[]}"#
        await model.load(asOf: try DocumentDecoder.decode(GymDay.self, from: Data(day.utf8)))
        #expect(model.section != nil && model.plan == nil && !model.runsGym)
        #expect(!StubURLProtocol.recorded(for: base).contains { $0.url?.path().hasSuffix("/setting-plan") == true })
    }

    @Test func anOlderInstanceShowsNoDate() async {
        let (service, _) = service(plan: { (404, "") })
        let model = page(service)
        await model.load()
        #expect(model.section != nil && model.plan == nil && !model.runsGym && model.error == nil)
    }

    @Test func aBouldersDayIsItsSectionsDate() async {
        let (session, base) = StubURLProtocol.session { request in
            let path = request.url!.path()
            let boulder = #"{"id":"\#(Self.boulder)","gymId":"\#(Self.gym)","gymName":"G","sectionId":"\#(Self.slab)","sectionName":"Slab","isSectionClosed":false,"name":"Red","isArchived":false,"isTakenDown":false,"addedByMe":false,"mayTakePart":true,"mayModerate":false,"shownAs":"hidden","rating":{"count":0},"logs":[]}"#
            let text = path.hasSuffix("/setting-plan") ? Self.plan : path.hasSuffix("/comments") ? #"{"comments":[]}"# : boulder
            return (200, Data(text.utf8))
        }
        let model = SectionBoulderModel(
            gymId: Self.gym, boulderId: Self.boulder, service: APIGymService(client: APIClient(baseURL: base, session: session)))
        await model.load()
        #expect(model.upUntil == nil)
        await model.readUntil()
        #expect(model.detail != nil && model.upUntil == CalendarDay(year: 2027, month: 1, day: 2))
    }

    @Test func aVisitorsReadCarriesTheDay() throws {
        let section = #"{"id":"\#(Self.slab)","gymId":"\#(Self.gym)","name":"Slab","boulders":[],"nextReset":"2027-01-14"}"#
        let read = try DocumentDecoder.decode(VisitorGymSection.self, from: Data(section.utf8))
        #expect(read.listed.nextReset == CalendarDay(year: 2027, month: 1, day: 14))
        let boulder = #"{"gymId":"\#(Self.gym)","sectionId":"\#(Self.slab)","sectionName":"Slab","nextReset":"2027-01-14","boulder":{"id":"\#(Self.boulder)","name":"Red","isTakenDown":false}}"#
        let one = try DocumentDecoder.decode(VisitorGymBoulderAnswer.self, from: Data(boulder.utf8))
        #expect(one.detail.nextReset == CalendarDay(year: 2027, month: 1, day: 14))
    }

    @Test func aSectionOfTheListCarriesTheDayAndAPastDayDoesNot() throws {
        let list = #"[{"id":"\#(Self.slab)","name":"Slab","boulderCount":1,"lastSet":null,"holdColors":[],"nextReset":"2027-01-14"}]"#
        let sections = try DocumentDecoder.decode([GymSection].self, from: Data(list.utf8))
        #expect(sections.first?.nextReset == CalendarDay(year: 2027, month: 1, day: 14))
        let older = #"[{"id":"\#(Self.slab)","name":"Slab","boulderCount":1,"holdColors":[]}]"#
        #expect(try DocumentDecoder.decode([GymSection].self, from: Data(older.utf8)).first?.nextReset == nil)
    }
}
