import Foundation
import Testing
@testable import Blocwerk

/// A gym's sections: what the instance sends, the filter, the days, and an instance without them.
@MainActor
struct GymSectionTests {
    private nonisolated static let gym = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000a001")!
    private nonisolated static let section = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000e001")!

    private func boulder(_ name: String, _ grade: String?, _ color: String? = nil, on day: String? = nil) -> SectionBoulder {
        SectionBoulder(
            id: UUID(), name: name, grade: grade, holdColor: color, setOn: day.flatMap(CalendarDay.init), rule: nil,
            isTakenDown: false, myBest: nil)
    }

    private func service(_ answer: @escaping @Sendable (URL) -> (Int, String)) -> (APIGymService, APIClient, URL) {
        let (session, base) = StubURLProtocol.session { request in
            let (status, text) = answer(request.url!)
            return (status, Data(text.utf8))
        }
        let client = APIClient(baseURL: base, session: session)
        return (APIGymService(client: client), client, base)
    }

    @Test func theAnswersAreRead() async throws {
        let (service, _, base) = service { url in
            url.path().hasSuffix("/boulders")
                ? (200, #"{"id":"6b1b0c2e-1111-4a6f-9c11-00000000e001","name":"Slab","isClosed":false,"hasArchive":true,"boulders":[{"id":"6b1b0c2e-1111-4a6f-9c11-00000000f001","name":"Yellow","grade":null,"holdColor":"several","setOn":"2026-12-20","rule":null,"isTakenDown":false,"myBest":"Flash"}]}"#)
                : (200, #"[{"id":"6b1b0c2e-1111-4a6f-9c11-00000000e001","name":"Slab","boulderCount":1,"lastSet":null,"holdColors":["yellow"]}]"#)
        }
        #expect(try await service.sections(of: Self.gym)?.first?.name == "Slab")
        let model = SectionPageModel(gymId: Self.gym, sectionId: Self.section, isArchive: true, service: service)
        await model.load()
        #expect(model.section?.boulders.first?.myBest == .flash && model.section?.boulders.first?.setOn?.day == 20)
        let asked = StubURLProtocol.recorded(for: base).compactMap(\.url).first { $0.path().hasSuffix("/boulders") }
        #expect(asked?.path() == "/api/v1/gyms/6b1b0c2e-1111-4a6f-9c11-00000000a001/sections/6b1b0c2e-1111-4a6f-9c11-00000000e001/boulders")
        #expect(asked?.query() == "archived=true")
    }

    @Test func anInstanceWithoutSectionsShowsTheGymWithoutThem() async {
        let (service, client, _) = service { url in
            url.path().hasSuffix("/sections") ? (404, "")
                : url.path().hasSuffix("/walls") ? (200, "[]")
                : url.path().hasSuffix("/ascents") ? (200, #"{"ascents":[]}"#)
                : (200, #"{"id":"6b1b0c2e-1111-4a6f-9c11-00000000a001","name":"Boulder Gym","address":"Munich","isHidden":false,"myRole":null}"#)
        }
        let model = GymPageModel(gymId: Self.gym, service: service, log: APIActivityService(client: client))
        await model.load()
        #expect(model.gym != nil && model.sections.isEmpty && model.sectionsError == nil && model.error == nil)
        #expect(model.hasReadSections)
    }

    @Test func aFailedReadOfTheSectionsStillLetsThePageGoOn() async {
        let (service, client, _) = service { url in url.path().hasSuffix("/sections") ? (500, "") : (404, "") }
        let model = GymPageModel(gymId: Self.gym, service: service, log: APIActivityService(client: client))
        #expect(!model.hasReadSections)
        await model.load()
        #expect(model.hasReadSections && model.sections.isEmpty && model.sectionsError != nil)
    }

    @Test func aSectionThatIsNotThereIsMissing() async {
        let (service, _, _) = service { _ in (404, "") }
        let model = SectionPageModel(gymId: Self.gym, sectionId: Self.section, isArchive: false, service: service)
        await model.load()
        #expect(model.isMissing && model.error == nil)
    }

    @Test func theFilterGoesByWhatTheRowsShow() {
        let all = [boulder("a", "5+", "red"), boulder("b", "6A", "blue"), boulder("c", "6B", "red"), boulder("d", nil, "several")]
        #expect(SectionFilter.colors(of: all) == ["red", "blue", "several"])
        #expect(SectionFilter.grades(of: all, usesFont: true) == ["5+", "6A", "6B"])
        // 5+ and 6A both read V2.
        #expect(SectionFilter.grades(of: all, usesFont: false) == ["V2", "V4-"])
        func names(_ filter: SectionFilter, font: Bool = true) -> [String] {
            filter.matches(in: all, usesFont: font).map(\.name)
        }
        #expect(names(SectionFilter()) == ["a", "b", "c", "d"])
        #expect(names(SectionFilter(color: "red")) == ["a", "c"])
        #expect(names(SectionFilter(from: "6A")) == ["b", "c"])
        #expect(names(SectionFilter(to: "6A")) == ["a", "b"])
        #expect(names(SectionFilter(from: "V2", to: "V2"), font: false) == ["a", "b"])
        #expect(names(SectionFilter(from: "6B", to: "6A")).isEmpty)
    }

    @Test func theFilterDropsWhatIsNoLongerOffered() {
        func left(_ filter: SectionFilter, _ boulders: [SectionBoulder]) -> SectionFilter {
            var filter = filter
            filter.dropGone(from: boulders)
            return filter
        }
        let all = [boulder("a", "5+", "red"), boulder("b", "6A", "blue"), boulder("c", "6B", "red")]
        #expect(left(SectionFilter(color: "red", from: "6A", to: "6B"), all) == SectionFilter(color: "red", from: "6A", to: "6B"))
        #expect(left(SectionFilter(from: "V2", to: "V9"), all) == SectionFilter(from: "V2"))
        #expect(left(SectionFilter(color: "green", from: "7A"), all) == SectionFilter())
        // One colour and one grade: the card offers neither.
        #expect(left(SectionFilter(color: "red", to: "6A"), [boulder("a", "6A", "red"), boulder("b", nil)]) == SectionFilter())
    }

    @Test func theBouldersComeByTheDayTheyWereSet() {
        let sets = SectionSet.sets(of: [
            boulder("a", nil, on: "2026-12-20"), boulder("b", nil, on: "2026-12-20"), boulder("c", nil, on: "2025-11-02"), boulder("d", nil),
        ])
        #expect(sets.map { $0.boulders.map(\.name) } == [["a", "b"], ["c"], ["d"]] && sets.last?.day == nil)
        let today = CalendarDay(year: 2026, month: 12, day: 23)
        #expect(SectionSet.text(CalendarDay(year: 2026, month: 12, day: 20), today: today) == "20 Dec")
        #expect(SectionSet.text(CalendarDay(year: 2025, month: 11, day: 2), today: today) == "2 Nov 2025")
    }

    @Test func aRowSaysTheColourUnlessItIsTheName() {
        #expect(SectionBoulderRow.facts(of: boulder("Red", nil, "red")) == nil)
        #expect(SectionBoulderRow.facts(of: boulder("Roof", nil, "several")) == "Several colours")
    }
}
