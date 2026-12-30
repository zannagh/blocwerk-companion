import Foundation
import Testing
@testable import Blocwerk

/// A gym's report queue: what is asked for, what keeping and removing send, and what stands after a lost answer.
@MainActor
struct GymReportsTests {
    private nonisolated static let gym = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000a001")!
    private nonisolated static let reportId = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000d201")!
    private nonisolated static let path = "/api/v1/gyms/6b1b0c2e-1111-4a6f-9c11-00000000a001/reports"

    private nonisolated static func report(_ kind: String = "Boulder", status: String = "Open") -> String {
        #"{"id":"\#(reportId)","sectionName":"Slab","kind":"\#(kind)","targetId":"6b1b0c2e-1111-4a6f-9c11-00000000f001","reason":"Spam","note":null,"text":"Yellow","status":"\#(status)","createdAt":"2026-12-29T09:00:00.1234567+00:00","handledAt":null}"#
    }

    private nonisolated static func details(role: String) -> String {
        #"{"id":"\#(gym)","name":"Boulder Gym","kind":"Gym","address":"Munich","isHidden":false,"myRole":\#(role)}"#
    }

    private func opened(
        role: String = #""Moderator""#, list: (Int, String)? = nil, change: (Int, String) = (204, "")
    ) async -> (GymReportsModel, URL) {
        let answer = list ?? (200, "[\(Self.report())]")
        let (session, base) = StubURLProtocol.session { request in
            let (status, text) = request.httpMethod != "GET" ? change
                : request.url!.path().hasSuffix("/reports") ? answer : (200, Self.details(role: role))
            return (status, Data(text.utf8))
        }
        let model = GymReportsModel(gymId: Self.gym, service: APIGymService(client: APIClient(baseURL: base, session: session)))
        await model.load()
        return (model, base)
    }

    private func listReads(_ base: URL) -> [String?] {
        StubURLProtocol.recorded(for: base).filter { $0.url?.path() == Self.path }.map { $0.url?.query() }
    }

    @Test func theOpenOnesAreReadAndTheClosedOnesOnlyWhenAskedFor() async {
        let (model, base) = await opened()
        #expect(model.reports.map(\.id) == [Self.reportId] && model.gym?.isAdmin == false)
        model.openOnly = false
        await model.load()
        #expect(listReads(base) == ["status=open", "status=all"])
    }

    @Test func keepingClosesTheReportAndTheListIsReadAgain() async {
        let (model, base) = await opened()
        await model.keep(model.reports[0])
        let post = StubURLProtocol.recorded(for: base).first { $0.httpMethod == "POST" }
        #expect(post?.url?.path() == "\(Self.path)/6b1b0c2e-1111-4a6f-9c11-00000000d201/dismiss")
        #expect(model.removed == nil && model.error == nil && listReads(base).count == 2)
    }

    @Test func removingSaysWhatWasRemoved() async {
        let (model, base) = await opened()
        let report = model.reports[0]
        await model.remove(report)
        let post = StubURLProtocol.recorded(for: base).first { $0.httpMethod == "POST" }
        #expect(post?.url?.path() == "\(Self.path)/6b1b0c2e-1111-4a6f-9c11-00000000d201/remove")
        #expect(model.removed == report && listReads(base).count == 2)
    }

    @Test func aLostAnswerReadsTheListAndClaimsNothing() async {
        let (model, base) = await opened(change: (502, ""))
        await model.remove(model.reports[0])
        #expect(model.error == GymReportsModel.readAgain && model.removed == nil && listReads(base).count == 2)
    }

    @Test func aRefusalUsesTheInstancesWords() async {
        let (model, _) = await opened(change: (404, #"{"message":"Report not found"}"#))
        await model.keep(model.reports[0])
        #expect(model.error == "Report not found" && model.removed == nil)
    }

    @Test func aClimberSeesNoReportsAndNoneAreAskedFor() async {
        let (model, base) = await opened(role: "null")
        #expect(model.isMissing && model.reports.isEmpty && !model.isUnsupported)
        #expect(listReads(base).isEmpty)
    }

    @Test func anInstanceWithoutTheRouteSaysSo() async {
        let (model, _) = await opened(list: (404, ""))
        #expect(model.isUnsupported && !model.isMissing && model.readError == nil)
    }

    @Test func theWordsFollowWhatIsReported() throws {
        func words(_ kind: String) throws -> [String] {
            let report = try DocumentDecoder.decode(GymReport.self, from: Data(Self.report(kind).utf8))
            return [report.kindWords, report.removeLabel]
        }
        #expect(try words("Boulder") == ["Boulder", "Take it down"])
        #expect(try words("BetaVideo") == ["Beta video", "Delete video"])
        #expect(try words("Comment") == ["Comment", "Delete comment"])
        #expect(try words("DisputeMessage") == ["Grade discussion message", "Delete comment"])
    }
}
