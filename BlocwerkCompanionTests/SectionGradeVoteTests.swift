import Foundation
import Testing
@testable import Blocwerk

/// Grade votes on a boulder of a gym's section, and the marks in the section's list.
@MainActor
struct SectionGradeVoteTests {
    private nonisolated static let gym = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000a001")!
    private nonisolated static let section = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000e001")!
    private nonisolated static let yellow = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000f001")!
    private nonisolated static let blue = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000f002")!
    private nonisolated static let gymPath = "/api/v1/gyms/6b1b0c2e-1111-4a6f-9c11-00000000a001"

    private nonisolated static func row(_ id: UUID, _ grade: String) -> String {
        #"{"id":"\#(id.uuidString)","name":"One","grade":\#(grade),"holdColor":null,"setOn":null,"rule":null,"isTakenDown":false,"myBest":null}"#
    }

    private nonisolated static let list =
        #"{"id":"\#(section.uuidString)","name":"Slab","isClosed":false,"hasArchive":false,"boulders":[\#(row(yellow, "\"6A\"")),\#(row(blue, "null"))]}"#

    /// A section with these disputes; an answer that is no 200 has no body.
    private func section(disputes status: Int, _ answer: String = "") -> (SectionPageModel, URL) {
        let (session, base) = StubURLProtocol.session { request in
            let path = request.url!.path()
            if path.hasSuffix("/grade-disputes") {
                return (status, Data(answer.utf8))
            }
            return path.hasSuffix("/boulders") ? (200, Data(Self.list.utf8)) : (404, Data())
        }
        let service = APIGymService(client: APIClient(baseURL: base, session: session))
        return (SectionPageModel(gymId: Self.gym, sectionId: Self.section, isArchive: false, service: service), base)
    }

    @Test func theListMarksItsDisputedGrades() async {
        let answer = #"{"disputes":[{"boulderId":"\#(Self.yellow.uuidString)","lap":1,"grade":"6B"},{"boulderId":"\#(Self.blue.uuidString)","lap":1,"grade":"6B"}]}"#
        let (model, base) = section(disputes: 200, answer)
        await model.load()
        #expect(model.marks.on("6A", boulder: Self.yellow, lapGrades: nil)?.bubble == "6B?")
        #expect(model.marks.on("6A", boulder: Self.blue, lapGrades: nil) == nil)
        let asked = StubURLProtocol.recorded(for: base).compactMap { $0.url?.path() }
        #expect(asked.contains("\(Self.gymPath)/sections/6b1b0c2e-1111-4a6f-9c11-00000000e001/grade-disputes"))
    }

    @Test(arguments: [404, 500])
    func withoutTheDisputesTheListStands(status: Int) async {
        let (model, _) = section(disputes: status)
        await model.load()
        #expect(model.section?.boulders.count == 2 && model.error == nil && model.marks == GradeMarks())
    }

    @Test(arguments: [true, false])
    func whoCannotVoteAnyMoreTakesTheirVoteBackInASectionOnly(inSection: Bool) async throws {
        let mine = #""mine":{"grade":"6A+","label":"6A+"}"#
        let recorder = Recorder<String>()
        let (session, base) = StubURLProtocol.session { request in
            _ = recorder.add(request.httpMethod ?? "")
            let said = request.httpMethod == "DELETE" ? #""mine":null"# : mine
            let laps = #"{"laps":[{"lap":1,"setGrade":"6A","setLabel":"6A","disputed":false,"votes":[],"leading":null,"#
                + said + #","below":null,"above":null,"canVote":false,"canDecide":false}]}"#
            return (200, Data(laps.utf8))
        }
        let service = HTTPGradeVoteService(client: APIClient(baseURL: base, session: session))
        let place: BoulderPlace = inSection ? .section(gymId: Self.gym, sectionId: Self.section) : .wall(Self.section)
        let votes = GradeVotesModel(boulder: place.path(of: Self.yellow), offersTakeBack: inSection)
        await votes.load(service)
        let block = try #require(votes.blocks.first)
        #expect(votes.isShown == inSection && votes.onlyTakesBack(block) == inSection)
        guard inSection else {
            return
        }
        await votes.vote(service, on: block, grade: nil)
        #expect(!votes.isShown && recorder.all == ["GET", "DELETE"])
        #expect(StubURLProtocol.recorded(for: base).last?.url?.path()
            == "\(Self.gymPath)/boulders/6b1b0c2e-1111-4a6f-9c11-00000000f001/grade-vote")
    }
}
