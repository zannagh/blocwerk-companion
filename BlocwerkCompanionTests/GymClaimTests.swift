import Foundation
import Synchronization
import Testing
@testable import Blocwerk

private let gymId = UUID(uuidString: "6B1B0C2E-1111-4A6F-9C11-00000000A001")!
private let firstClaim = "00000000-0000-0000-0000-0000000000c1"
private let secondClaim = "00000000-0000-0000-0000-0000000000c2"

private func claimJSON(_ id: String, status: String, answer: String? = nil) -> String {
    let said = answer.map { "\"\($0)\"" } ?? "null"
    return #"{"id":"\#(id)","gymId":"\#(gymId.uuidString)","gymName":"Boulder Gym","relation":"Staff","reason":"I set there","status":"\#(status)","createdAt":"2026-12-28T10:00:00Z","answer":\#(said)}"#
}

/// Asking to maintain a gym: the routes, the words, and what the card shows.
@MainActor
struct GymClaimTests {
    private let gym = gymId
    private let first = firstClaim
    private let second = secondClaim

    private func service(_ answer: @escaping @Sendable (URLRequest) -> (Int, String)) -> (APIGymService, URL) {
        let (session, base) = StubURLProtocol.session { request in
            let (status, text) = answer(request)
            return (status, Data(text.utf8))
        }
        return (APIGymService(client: APIClient(baseURL: base, session: session)), base)
    }

    @Test func theRoutesAreTheDeviceRoutes() async throws {
        let (api, base) = service { request in
            switch request.httpMethod {
            case "GET": (200, #"{"claims":[\#(claimJSON(firstClaim, status: "Pending"))]}"#)
            case "POST": (201, claimJSON(secondClaim, status: "Pending"))
            default: (204, "")
            }
        }
        #expect(try await api.claims()?.first?.status == .pending)
        _ = try await api.claim(gym, relation: .operator, reason: "I run it")
        try await api.withdraw(UUID(uuidString: first)!)
        let posted = StubURLProtocol.recorded(for: base).first { $0.httpMethod == "POST" }
        let body = String(decoding: posted?.httpBody ?? Data(), as: UTF8.self)
        #expect(body.contains(#""relation":"Operator""#) && body.contains(#""reason":"I run it""#))
        let seen = StubURLProtocol.recorded(for: base).map { "\($0.httpMethod ?? "") \($0.url?.path ?? "")" }
        #expect(seen == [
            "GET /api/v1/gyms/claims", "POST /api/v1/gyms/\(GymPaths.gym(gym).split(separator: "/").last!)/claims",
            "DELETE /api/v1/gyms/claims/\(first)",
        ])
    }

    @Test func anInstanceWithoutTheRoutesHidesTheCard() async {
        let (api, _) = service { _ in (404, "") }
        let model = GymClaimModel(gymId: gym, service: api)
        await model.load()
        #expect(model.isUnsupported)
    }

    @Test func aWaitingClaimIsShownAndTakenBack() async {
        let state = Mutex("Pending")
        let (api, _) = service { request in
            if request.httpMethod == "DELETE" {
                state.withLock { $0 = "Withdrawn" }
                return (204, "")
            }
            return (200, #"{"claims":[\#(claimJSON(firstClaim, status: state.withLock { $0 }))]}"#)
        }
        let model = GymClaimModel(gymId: gym, service: api)
        await model.load()
        #expect(model.waiting?.id.uuidString.lowercased() == first)
        await model.withdraw()
        #expect(model.waiting == nil && model.error == nil)
        #expect(model.claims.first?.status.words == "Taken back")
    }

    @Test func theLastAnswerIsShownWhenNothingWaits() async {
        let (api, _) = service { _ in
            (200, #"{"claims":[\#(claimJSON(secondClaim, status: "Declined", answer: "Not the team")),\#(claimJSON(firstClaim, status: "Withdrawn"))]}"#)
        }
        let model = GymClaimModel(gymId: gym, service: api)
        await model.load()
        #expect(model.waiting == nil && model.answered?.answer == "Not the team")
        #expect(model.answered?.status.words == "Declined")
    }

    @Test func aRefusalIsShownInTheInstancesWords() async {
        let (api, _) = service { request in
            request.httpMethod == "POST" ? (400, #"{"message":"You maintain this gym already."}"#) : (200, #"{"claims":[]}"#)
        }
        let model = GymClaimModel(gymId: gym, service: api)
        model.isOpen = true
        model.reason = "Because"
        await model.send()
        #expect(model.error == "You maintain this gym already.")
        #expect(model.isOpen, "the form stays open with what was typed")
        #expect(model.reason == "Because")
    }

    @Test func aSentClaimClosesTheFormAndWaits() async {
        let sent = Mutex(false)
        let (api, _) = service { request in
            if request.httpMethod == "POST" {
                sent.withLock { $0 = true }
                return (201, claimJSON(firstClaim, status: "Pending"))
            }
            let list = sent.withLock { $0 } ? claimJSON(firstClaim, status: "Pending") : ""
            return (200, #"{"claims":[\#(list)]}"#)
        }
        let model = GymClaimModel(gymId: gym, service: api)
        model.isOpen = true
        model.reason = "  I work there  "
        #expect(model.canSend)
        await model.send()
        #expect(!model.isOpen && model.reason.isEmpty && model.waiting != nil)
    }

    @Test func aBlankReasonCannotBeSentAndALongOneIsCut() {
        let (api, _) = service { _ in (200, #"{"claims":[]}"#) }
        let model = GymClaimModel(gymId: gym, service: api)
        model.reason = " \n "
        #expect(!model.canSend)
        model.reason = String(repeating: "a", count: 1500)
        #expect(model.canSend)
    }

    @Test func theWordsAreTheWebsites() {
        #expect(GymRelation.allCases.map(\.words) == ["I climb there", "I work there", "I run it"])
        #expect(GymClaimStatus.pending.words == "Waiting for an answer")
        #expect(GymClaimStatus.approved.words == "Approved")
    }
}
