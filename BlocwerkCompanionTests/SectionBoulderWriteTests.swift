import Foundation
import Testing
@testable import Blocwerk

/// Adding, changing and archiving a boulder of a gym's section: what is sent, and what a refusal or a lost answer says.
@MainActor
struct SectionBoulderWriteTests {
    private nonisolated static let gym = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000a001")!
    private nonisolated static let section = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000e001")!
    private nonisolated static let boulder = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000f001")!
    private nonisolated static let gymPath = "/api/v1/gyms/6b1b0c2e-1111-4a6f-9c11-00000000a001"
    private nonisolated static let list = "\(gymPath)/sections/6b1b0c2e-1111-4a6f-9c11-00000000e001/boulders"
    private nonisolated static let page = "\(gymPath)/boulders/6b1b0c2e-1111-4a6f-9c11-00000000f001"
    private nonisolated static let row =
        #"{"id":"6b1b0c2e-1111-4a6f-9c11-00000000f001","name":"Yellow","grade":"6A+","holdColor":"yellow","setOn":null,"rule":null,"isTakenDown":false,"myBest":null}"#
    private static let today = CalendarDay(year: 2026, month: 12, day: 24)

    private nonisolated static func sectionBody(_ more: String) -> String {
        #"{"id":"6b1b0c2e-1111-4a6f-9c11-00000000e001","name":"Slab","isClosed":false,"hasArchive":false,"boulders":[]\#(more)}"#
    }

    private nonisolated static func detail(_ more: String, name: String = "Yellow", grade: String = #""5+""#) -> String {
        #"{"id":"6b1b0c2e-1111-4a6f-9c11-00000000f001","gymId":"6b1b0c2e-1111-4a6f-9c11-00000000a001","gymName":"Gym","sectionId":"6b1b0c2e-1111-4a6f-9c11-00000000e001","sectionName":"Slab","isSectionClosed":false,"name":"\#(name)","grade":\#(grade),"holdColor":"yellow","setOn":"2026-12-04","rule":"no arete","isArchived":false,"isTakenDown":false,"addedBy":null,"addedByMe":false,"mayTakePart":true,"mayModerate":false,"shownAs":"Named","rating":{"average":null,"count":0,"mine":null},"logs":[]\#(more)}"#
    }

    private func service(_ answer: @escaping @Sendable (URLRequest) -> (Int, String)) -> (APIGymService, URL) {
        let (session, base) = StubURLProtocol.session { request in
            let (status, text) = answer(request)
            return (status, Data(text.utf8))
        }
        return (APIGymService(client: APIClient(baseURL: base, session: session)), base)
    }

    private func adding(_ more: String = #","mayAdd":true,"mayManage":true"#, post: @escaping @Sendable () -> (Int, String))
        async -> (SectionBoulderAddModel, URL) {
        let (service, base) = service { request in
            request.httpMethod == "POST" ? post()
                : request.url!.path().hasSuffix("/similar") ? (200, "[\(Self.row)]") : (200, Self.sectionBody(more))
        }
        let model = SectionBoulderAddModel(gymId: Self.gym, sectionId: Self.section, usesFont: true, service: service)
        await model.load(today: Self.today)
        return (model, base)
    }

    private func bodies(_ base: URL, _ method: String) throws -> [[String: String]] {
        try StubURLProtocol.recorded(for: base).filter { $0.httpMethod == method }.map {
            try JSONDecoder().decode([String: String].self, from: $0.httpBody ?? Data())
        }
    }

    @Test func aBoulderIsAddedAndTheDayStaysForTheNext() async throws {
        let (model, base) = await adding { (200, Self.row) }
        #expect(model.dayIsKnown && model.form.setOn == Self.today && !model.form.isComplete)
        model.form.color = "yellow"
        model.form.pick(grade: "6A+")
        model.form.name = "  "
        model.form.rule = " no arete "
        await model.look()
        #expect(model.similar.map(\.id) == [Self.boulder])
        let asked = try #require(StubURLProtocol.recorded(for: base).last?.url)
        #expect(asked.path() == "\(Self.list)/similar" && asked.query() == "grade=6A%2B&holdColor=yellow")
        #expect(await model.add()?.id == Self.boulder)
        var sent = try #require(try bodies(base, "POST").first)
        #expect(sent.removeValue(forKey: "clientRequestId") != nil)
        #expect(sent == ["grade": "6A+", "holdColor": "yellow", "setOn": "2026-12-24", "rule": "no arete"])
        #expect(StubURLProtocol.recorded(for: base).last?.url?.path() == Self.list)
        #expect(model.added.count == 1 && model.similar.isEmpty)
        #expect(model.form.color == nil && model.form.grade.grade == nil && model.form.rule.isEmpty && model.form.setOn == Self.today)
    }

    @Test func aLostAnswerIsSentAgainWithItsKeyAndAnotherBoulderWithANewOne() async throws {
        let answers = Recorder<Int>()
        let (model, base) = await adding { answers.add(1) == 1 ? (500, "") : (200, Self.row) }
        model.form.color = "yellow"
        model.form.pick(grade: "6A+")
        #expect(await model.add() == nil)
        #expect(model.error?.contains("won't be added twice") == true && model.form.isComplete)
        #expect(await model.add() != nil)
        model.form.color = "yellow"
        model.form.pick(grade: "6A+")
        #expect(await model.add() != nil)
        let keys = try bodies(base, "POST").compactMap { $0["clientRequestId"] }
        #expect(keys.count == 3 && keys[0] == keys[1] && keys[1] != keys[2])
    }

    @Test func aRefusalKeepsTheInstancesWordsAndWhatWasEntered() async {
        let (model, _) = await adding { (400, #"{"message":"This section is full."}"#) }
        model.form.color = "yellow"
        model.form.pick(grade: "6A+")
        #expect(await model.add() == nil)
        #expect(model.error == "This section is full." && model.form.isComplete && model.added.isEmpty)
    }

    @Test func aClimberIsNotGivenADayAndAnOlderInstanceOffersNothing() async {
        let (climber, _) = await adding(#","mayAdd":true,"mayManage":false"#) { (200, "") }
        #expect(!climber.dayIsKnown && climber.form.setOn == nil && climber.section?.mayAdd == true)
        let (older, _) = await adding("") { (200, "") }
        #expect(older.section != nil && older.section?.mayAdd == nil && older.form.setOn == nil)
    }

    @Test func aChangeSendsTheWholeBoulderAndTheGradeOnlyWhenPicked() async throws {
        let (service, base) = service { request in
            (200, request.httpMethod == "PUT" ? Self.row : Self.detail(#","mayEdit":true,"mayGrade":true"#))
        }
        let model = SectionBoulderEditModel(gymId: Self.gym, boulderId: Self.boulder, usesFont: false, service: service)
        await model.load()
        // Called by its colour: no name of its own.
        #expect(model.form?.name.isEmpty == true && model.form?.rule == "no arete" && model.form?.grade.label == "V2" && model.gradeIsOpen)
        model.form?.show(font: true)
        #expect(await model.save())
        model.form?.pick(grade: "6A+")
        model.form?.rule = ""
        model.form?.name = "Slab one"
        #expect(await model.save())
        let sent = try bodies(base, "PUT")
        #expect(sent[0] == ["holdColor": "yellow", "setOn": "2026-12-04", "rule": "no arete"])
        #expect(sent[1] == ["holdColor": "yellow", "setOn": "2026-12-04", "grade": "6A+", "name": "Slab one"])
        #expect(StubURLProtocol.recorded(for: base).last?.url?.path() == Self.page)
    }

    @Test(arguments: ["", #","mayEdit":false"#])
    func aBoulderThatIsNotTheReadersToChangeOpensNoForm(more: String) async {
        let (service, _) = service { _ in (200, Self.detail(more)) }
        let model = SectionBoulderEditModel(gymId: Self.gym, boulderId: Self.boulder, usesFont: true, service: service)
        await model.load()
        #expect(model.isMissing && model.form == nil)
    }

    @Test func goneAndBackGoToTheirRoutes() async {
        let (service, base) = service { request in
            request.url!.path().hasSuffix("/bring-back-all") ? (200, #"{"broughtBack":1,"left":2}"#) : (204, "")
        }
        let model = SectionBoulderActionsModel(gymId: Self.gym, boulderId: Self.boulder, service: service)
        #expect(await model.archive())
        #expect(await model.bringBack())
        #expect(model.said == nil)
        #expect(await model.bringBackAll())
        #expect(model.said == "1 boulder brought back. 2 did not fit: the section is full.")
        let asked = StubURLProtocol.recorded(for: base)
        #expect(asked.allSatisfy { $0.httpMethod == "POST" })
        #expect(asked.compactMap { $0.url?.path() } == ["archive", "bring-back", "bring-back-all"].map { "\(Self.page)/\($0)" })
    }

    @Test func aRefusedChangeSaysWhy() async {
        let (service, _) = service { _ in (403, #"{"message":"You can't change the boulders of this section."}"#) }
        let model = SectionBoulderActionsModel(gymId: Self.gym, boulderId: Self.boulder, service: service)
        #expect(await model.archive() == false)
        #expect(model.error == "You can't change the boulders of this section." && !model.isBusy)
    }
}
