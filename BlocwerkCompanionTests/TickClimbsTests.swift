import Foundation
import Testing
@testable import Blocwerk

/// "Tick climbs" on an activity with a length and nothing ticked: the rule, the clamp, and the times that are sent.
@MainActor
struct TickClimbsTests {
    private let start = Date(timeIntervalSince1970: 1_797_000_000) // 2026-12-11 14:40:00 UTC
    private let now = Date(timeIntervalSince1970: 1_798_010_130)

    private func detail(minutes: Int = 55, ticked: Bool = false, offers: String? = nil) throws -> ActivityDetail {
        let boulders = ticked ? #"[{"boulderName":"A","grade":"6B","bestResult":"Send","attemptCount":1}]"# : "[]"
        let flag = offers.map { #","offersTickClimbs":\#($0)"# } ?? ""
        let json = """
            {"id":"\(UUID())","startedAt":"2026-12-12T14:40:00Z","durationMinutes":\(minutes),"durationIsManual":true,
            "boulders":\(boulders),"hangboard":[],"pullups":[],"wallName":null\(flag)}
            """
        return try DocumentDecoder.decode(ActivityDetail.self, from: Data(json.utf8))
    }

    @Test func withoutTheFlagTheRuleIsALengthAndNothingTicked() throws {
        #expect(try detail().canTickClimbs)
        #expect(try !detail(ticked: true).canTickClimbs)
        #expect(try !detail(minutes: 0).canTickClimbs)
    }

    @Test func theInstancesFlagDecides() throws {
        #expect(try !detail(offers: "false").canTickClimbs)
        #expect(try detail(ticked: true, offers: "true").canTickClimbs)
    }

    @Test func anOddFlagIsNoAnswerAndDoesNotBreakTheActivity() throws {
        #expect(try detail(offers: #""yes""#).canTickClimbs)
        #expect(try detail(offers: "null").canTickClimbs)
        #expect(try !detail(ticked: true, offers: "7").canTickClimbs)
    }

    @Test func theButtonIsHiddenWhileTheOpenLoggingSessionIsThisActivity() throws {
        let shown = try detail()
        func session(of activityId: UUID?) -> ClimbingSession {
            ClimbingSession(id: UUID(), wallId: nil, startedAt: start, endedAt: nil, activityId: activityId)
        }
        #expect(!shown.canTickClimbs(whileLogging: session(of: shown.id)))
        #expect(shown.canTickClimbs(whileLogging: session(of: UUID())))
        #expect(shown.canTickClimbs(whileLogging: session(of: nil)))
        #expect(shown.canTickClimbs(whileLogging: nil))
    }

    @Test func theLengthIsKeptBetweenTenAndSevenHundredTwenty() throws {
        #expect(try detail(minutes: 5).tickClimbsMinutes == 10)
        #expect(try detail(minutes: 55).tickClimbsMinutes == 55)
        #expect(try detail(minutes: 900).tickClimbsMinutes == 720)
    }

    @Test func theFlowBeginsAtThePlaceAndSendsTheActivitysStartAndLength() async throws {
        let (session, base) = StubURLProtocol.session { _ in
            (200, Data(#"{"session":{"id":"\#(UUID())","wallId":null,"startedAt":"2026-12-12T14:40:00+00:00","endedAt":"2026-12-12T15:35:00+00:00","gymId":"\#(UUID())","place":"gym"}}"#.utf8))
        }
        let service = APIActivityService(client: APIClient(baseURL: base, session: session))
        let time = now
        let flow = PastFlowModel(
            service: service, timeZone: .gmt, now: { time }, times: (start, 900))
        #expect(flow.step == .place && flow.startsAtPlace)
        flow.back()
        #expect(flow.step == .place, "there is no step for the times")
        await flow.open(.gym(UUID()))
        #expect(flow.opened != nil)
        let request = try #require(StubURLProtocol.recorded(for: base).first)
        let body = try #require(JSONSerialization.jsonObject(with: request.httpBody ?? Data()) as? [String: Any])
        #expect(request.url?.path() == "/api/v1/me/sessions/past/open")
        #expect(body["startedAt"] as? String == "2026-12-11T14:40:00Z" && body["minutes"] as? Int == 720)
    }
}
