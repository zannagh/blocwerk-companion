import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// The grade pad: what a tap sends, what stays after a failed save, and taking a climb back.
@MainActor
struct GradeLogTests {
    private nonisolated static let climbId = "6b1b0c2e-1111-4a6f-9c11-00000000c001"
    private let defaults = UserDefaults(suiteName: "GradeLogTests-\(UUID().uuidString)")!

    private nonisolated static func climb(_ grade: String, _ type: String = "Send") -> Data {
        Data(#"{"id":"\#(climbId)","gymId":null,"grade":"\#(grade)","type":"\#(type)","loggedAt":"2026-12-23T07:30:00+00:00","clientRequestId":null,"activityId":null,"withoutGym":true}"#.utf8)
    }

    private func pad(
        gymId: UUID? = nil, _ answers: @escaping @Sendable (URLRequest) -> (Int, Data)
    ) -> (GradeLogModel, URL) {
        let (session, base) = StubURLProtocol.session(answers)
        let service = APIActivityService(client: APIClient(baseURL: base, session: session))
        return (GradeLogModel(service: service, gymId: gymId, defaults: defaults), base)
    }

    private func sent(_ base: URL) throws -> [GradeClimbRequest] {
        try StubURLProtocol.recorded(for: base).filter { $0.httpMethod == "POST" }
            .map { try JSONDecoder().decode(GradeClimbRequest.self, from: $0.httpBody ?? Data()) }
    }

    @Test func aClimbIsLoggedSaidAndTakenBack() async throws {
        let (model, base) = pad { $0.httpMethod == "DELETE" ? (204, Data()) : (200, Self.climb("6B")) }
        await model.log(.send)
        #expect(StubURLProtocol.recorded(for: base).isEmpty, "nothing is picked yet")
        model.pick("6B")
        await model.log(.send)
        #expect(model.lastLogged == "Logged 6B · Send" && model.choice.grade == nil && model.error == nil)
        await model.undo()
        #expect(model.last == nil && model.error == nil)
        let asked = StubURLProtocol.recorded(for: base).map { "\($0.httpMethod ?? "") \($0.url?.path() ?? "")" }
        #expect(asked == ["POST /api/v1/me/grade-ascents", "DELETE /api/v1/me/grade-ascents/\(Self.climbId)"])
    }

    @Test func aFailedSaveKeepsThePickAndTheSameTapKeepsItsKey() async throws {
        let isDown = Mutex(true)
        let (model, base) = pad { _ in isDown.withLock { $0 } ? (503, Data()) : (200, Self.climb("6B")) }
        model.pick("6B")
        await model.log(.send)
        #expect(model.choice.grade == "6B" && model.last == nil && model.error != nil)
        await model.log(.flash)
        await model.log(.send)
        isDown.withLock { $0 = false }
        await model.log(.send)
        #expect(model.error == nil && model.choice.grade == nil)
        model.pick("6B")
        await model.log(.send)
        let keys = try sent(base).map(\.clientRequestId)
        // Another tap in between is another climb; after a save the same grade is a new one.
        #expect(keys.count == 5 && keys[2] == keys[3] && Set(keys).count == 4)
    }

    @Test func theScaleChangesTheLabelsNotTheGrade() async throws {
        let (model, base) = pad { $0.httpMethod == "PATCH" ? (500, Data()) : (200, Self.climb("6A")) }
        model.pick("6A")
        model.follow(font: false)
        #expect(model.choice.label == "V2" && model.grades.contains("V5"))
        await model.log(.send)
        #expect(try sent(base).map(\.grade) == ["6A"])
        #expect(model.lastLogged == "Logged V2 · Send")
        // Not saved: back to the scale of before.
        await model.show(font: true)
        #expect(!model.choice.usesFont && model.error != nil)
        #expect(!GradeScalePreference.prefersFont(instance: WallCaches.partition(for: base), defaults: defaults))
    }

    @Test func aGymsClimbGoesToTheGym() async throws {
        let gym = UUID()
        let (model, base) = pad(gymId: gym) { _ in (200, Self.climb("6B")) }
        model.pick("6B")
        await model.log(.send)
        #expect(StubURLProtocol.recorded(for: base).first?.url?.path() == "/api/v1/gyms/\(gym.uuidString.lowercased())/ascents")
    }

    @Test func aClimbTheInstanceNoLongerHasIsTakenBack() async {
        let (model, _) = pad { $0.httpMethod == "DELETE" ? (404, Data()) : (200, Self.climb("6B")) }
        model.pick("6B")
        await model.log(.send)
        await model.undo()
        #expect(model.last == nil && model.error == nil)
    }

    @Test func aFailureSaysWhatIsKnown() {
        func said(_ error: any Error) -> String { GradeLogError.message(for: error, saving: "6B · Send", type: .send) }
        #expect(said(URLError(.notConnectedToInternet)) == "6B · Send was not saved. Check your connection and tap Send again.")
        #expect(said(APIError.rejected(message: "No.")) == "6B · Send was not saved. No.")
        for lost in [URLError(.timedOut), URLError(.networkConnectionLost), APIError.status(502)] as [any Error] {
            #expect(said(lost) == "No answer came, so 6B · Send may not be saved. Please tap Send again: it won't count twice.")
        }
        #expect(said(APIError.status(403)).contains("was not saved"))
    }

    @Test func onlyAnInstanceWithTheRoutesTakesClimbsByGrade() async throws {
        for (status, takes) in [(200, true), (404, false)] {
            let (session, base) = StubURLProtocol.session { _ in (status, Data(#"{"ascents":[],"nextPage":null}"#.utf8)) }
            let service = APIActivityService(client: APIClient(baseURL: base, session: session))
            #expect(try await service.takesGradeClimbs() == takes)
        }
    }

    @Test func aClimbByGradeShowsInTheReadersScale() {
        let climb = BoulderAttemptSummary(boulderName: "6C", grade: "6C", bestResult: "Send", attemptCount: 2)
        #expect(climb.shownName(usesFont: false) == "V5" && climb.shownName(usesFont: true) == "6C")
        let boulder = BoulderAttemptSummary(boulderName: "Arete", grade: "6C", bestResult: "Send", attemptCount: 2)
        #expect(boulder.shownName(usesFont: false) == "Arete" && !boulder.isByGrade)
    }
}
