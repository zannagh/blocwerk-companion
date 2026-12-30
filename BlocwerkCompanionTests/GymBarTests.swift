import Foundation
import os
import Testing
@testable import Blocwerk

/// Barring somebody from a gym's sections: from what they left or from a report, and the list with lifting a bar.
@MainActor
struct GymBarTests {
    private nonisolated static let gym = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000a001")!
    private nonisolated static let target = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000f001")!
    private nonisolated static let path = "/api/v1/gyms/6b1b0c2e-1111-4a6f-9c11-00000000a001"
    private nonisolated static let list =
        #"[{"id":"6b1b0c2e-1111-4a6f-9c11-00000000d301","name":null,"fromKind":"BetaVideo","since":"2026-12-29T09:00:00.1234567+00:00"}]"#

    private func service(list: (Int, String) = (200, GymBarTests.list), change: (Int, String)) -> (APIGymService, URL) {
        let (session, base) = StubURLProtocol.session { request in
            let (status, text) = request.httpMethod == "GET" ? list : change
            return (status, Data(text.utf8))
        }
        return (APIGymService(client: APIClient(baseURL: base, session: session)), base)
    }

    private func opened(list: (Int, String) = (200, GymBarTests.list), change: (Int, String) = (204, "")) async -> (GymBarsModel, URL) {
        let (service, base) = service(list: list, change: change)
        let model = GymBarsModel(gymId: Self.gym, service: service)
        await model.load()
        return (model, base)
    }

    private var comment: GymBarSubject? {
        GymBarSubject(ReportTarget(kind: .comment, targetId: Self.target, wallId: nil, isInGym: true))
    }

    @Test func onlyWhatStandsInASectionStartsABar() {
        #expect(comment?.question.hasPrefix("Bar whoever wrote this comment?") == true)
        #expect(GymBarSubject(ReportTarget(kind: .comment, targetId: Self.target, wallId: UUID())) == nil)
        #expect(GymBarSubject(ReportTarget(kind: .gym, targetId: Self.gym, wallId: nil)) == nil)
    }

    @Test func aCommentsWriterIsBarredByTheComment() async throws {
        let (service, base) = service(change: (204, ""))
        let model = GymBarSheetModel(subject: try #require(comment), gymId: Self.gym, service: service)
        await model.bar()
        let post = StubURLProtocol.recorded(for: base).first
        #expect(post?.httpMethod == "POST" && post?.url?.path() == "\(Self.path)/bars")
        let body = try JSONDecoder().decode([String: String].self, from: post?.httpBody ?? Data())
        #expect(body == ["kind": "Comment", "targetId": "6b1b0c2e-1111-4a6f-9c11-00000000f001"])
        #expect(model.isDone && model.error == nil)
    }

    @Test func fromAReportTheReportIsNamed() async throws {
        let (service, base) = service(change: (204, ""))
        let report = GymReport(
            id: UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000d201")!, sectionName: "Slab", kind: "Boulder",
            targetId: Self.target, reason: "Spam", note: nil, text: nil, status: "Removed", createdAt: .now)
        let model = GymBarSheetModel(subject: GymBarSubject(report), gymId: Self.gym, service: service)
        await model.bar()
        let post = StubURLProtocol.recorded(for: base).first
        #expect(post?.url?.path() == "\(Self.path)/reports/6b1b0c2e-1111-4a6f-9c11-00000000d201/bar")
        #expect(model.isDone && model.subject.question.hasPrefix("Bar whoever added this boulder?"))
    }

    @Test func aRefusalUsesTheInstancesWordsAndALostAnswerClaimsNothing() async throws {
        let (refusing, _) = service(change: (400, #"{"message":"They can't be barred."}"#))
        let refused = GymBarSheetModel(subject: try #require(comment), gymId: Self.gym, service: refusing)
        await refused.bar()
        #expect(refused.error == "They can't be barred." && !refused.isDone)
        let (losing, _) = service(change: (502, ""))
        let lost = GymBarSheetModel(subject: try #require(comment), gymId: Self.gym, service: losing)
        await lost.bar()
        #expect(lost.error == GymBarSheetModel.unknown && !lost.isDone)
    }

    @Test func theListSaysWhoAndSinceWhen() async {
        let (model, _) = await opened()
        #expect(model.shows && model.bars.first?.who == "Somebody who doesn't show their name")
        #expect(model.bars.first?.sinceWords.hasSuffix(", for a video") == true)
        let (nobody, _) = await opened(list: (200, "[]"))
        #expect(!nobody.shows && !nobody.isUnsupported)
        let (older, _) = await opened(list: (404, ""))
        #expect(!older.shows && older.isUnsupported)
    }

    @Test func aBarIsLiftedAndWhatTheyAddedTakenDown() async {
        let (model, base) = await opened()
        await model.lift(model.bars[0])
        #expect(model.said == "They can take part again.")
        let delete = StubURLProtocol.recorded(for: base).first { $0.httpMethod == "DELETE" }
        #expect(delete?.url?.path() == "\(Self.path)/bars/6b1b0c2e-1111-4a6f-9c11-00000000d301")
        for (count, said) in [(3, "Taken down: 3."), (0, "There was nothing left to take down.")] {
            let (other, asked) = await opened(change: (200, #"{"takenDown":\#(count)}"#))
            await other.takeDown(other.bars[0])
            #expect(other.said == said)
            let post = StubURLProtocol.recorded(for: asked).first { $0.httpMethod == "POST" }
            #expect(post?.url?.path().hasSuffix("/bars/6b1b0c2e-1111-4a6f-9c11-00000000d301/take-down") == true)
        }
    }

    @Test func aLostAnswerReadsTheListAgain() async {
        let (model, base) = await opened(change: (502, ""))
        await model.lift(model.bars[0])
        #expect(model.error == GymSettingsModel.readAgain && model.said == nil)
        await model.takeDown(model.bars[0])
        #expect(model.error == GymBarsModel.takeDownLost && model.said == nil)
        #expect(StubURLProtocol.recorded(for: base).filter { $0.httpMethod == "GET" }.count == 3)
    }

    @Test(arguments: [403, 404])
    func namesLeaveTheScreenWithTheAdminRole(status: Int) async {
        let lost = OSAllocatedUnfairLock(initialState: false)
        let (session, base) = StubURLProtocol.session { _ in
            lost.withLock { $0 } ? (status, Data()) : (200, Data(Self.list.utf8))
        }
        let model = GymBarsModel(gymId: Self.gym, service: APIGymService(client: APIClient(baseURL: base, session: session)))
        await model.load()
        #expect(!model.bars.isEmpty)
        lost.withLock { $0 = true }
        await model.load()
        #expect(model.bars.isEmpty)
    }

    @Test(arguments: [(200, "[]", true), (403, #"{"message":"No."}"#, false), (404, "", false)])
    func theMenuOffersItOnlyWhereTheListIsAnswered(status: Int, text: String, offered: Bool) async {
        let (service, _) = service(list: (status, text), change: (204, ""))
        #expect(await GymBarOffer.mayBar(in: Self.gym, service) == offered)
    }
}
