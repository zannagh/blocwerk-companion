import Foundation
import Testing
@testable import Blocwerk

/// What a visitor's request may be, and what is made of the answer.
struct VisitorGymAPITests {
    private typealias Samples = VisitorGymSamples
    private let origin = URL(string: "https://gym.example")!
    private let gym = VisitorGymSamples.gym.uuidString.lowercased()

    private func authorize(_ text: String, method: String = "GET") async throws -> URLRequest {
        var request = URLRequest(url: URL(string: text)!)
        request.httpMethod = method
        request.setValue("Bearer private", forHTTPHeaderField: "Authorization")
        request.setValue("session=private", forHTTPHeaderField: "Cookie")
        return try await PublicWallAuthorizer(origin: origin, scope: .gyms).authorize(request)
    }

    @Test func theFourReadsAreLetThroughWithoutKeyOrCookie() async throws {
        let reads = [
            "api/gyms/visitor", "api/gyms/visitor?page=0", "api/gyms/visitor?page=12", "api/gyms/\(gym)/visitor",
            "api/gyms/\(gym)/sections/\(gym)/visitor", "api/gyms/\(gym)/boulders/\(gym)/visitor",
        ]
        for read in reads {
            let request = try await authorize("https://gym.example/\(read)")
            #expect(request.value(forHTTPHeaderField: "Authorization") == nil)
            #expect(request.value(forHTTPHeaderField: "Cookie") == nil && !request.httpShouldHandleCookies)
        }
    }

    @Test func nothingElseFits() async {
        let refused = [
            "api/gyms", "api/gyms/\(gym)", "api/v1/gyms/\(gym)/visitor", "api/gyms/7/visitor",
            "api/gyms/\(gym)/visitor/", "api/gyms//visitor", "api/gyms/\(gym)//visitor", "api/gyms/../walls/visitor",
            "api/gyms/\(gym)/sections/../visitor", "api/gyms/\(gym)/walls/\(gym)/visitor",
            "api/gyms/\(gym)/sections/\(gym)/boulders/visitor", "api/gyms/visitor?page=123",
            "api/gyms/visitor?page=a", "api/gyms/visitor?limit=1", "api/gyms/visitor?page=1&x=1",
            "api/gyms/\(gym)/visitor?page=1",
        ]
        for path in refused {
            await #expect(throws: APIError.status(403), "\(path)") {
                try await authorize("https://gym.example/\(path)")
            }
        }
        await #expect(throws: APIError.status(403)) {
            try await authorize("https://other.example/api/gyms/visitor")
        }
        await #expect(throws: APIError.status(405)) {
            try await authorize("https://gym.example/api/gyms/visitor", method: "POST")
        }
    }

    @Test func theOtherScopesTakeNoGymRead() async {
        let request = URLRequest(url: URL(string: "https://gym.example/api/gyms/visitor")!)
        for scope in [PublicWallAuthorizer.Scope.directory, .wall(UUID())] {
            await #expect(throws: APIError.status(403)) {
                try await PublicWallAuthorizer(origin: origin, scope: scope).authorize(request)
            }
        }
    }

    @Test func everyNullAndAbsentFieldIsRead() async throws {
        let (api, _) = Samples.turns([(200, #"{"gyms":[{"id":"\#(gym)","name":"H","address":""}],"nextPage":null}"#)])
        let page = try #require(try await api.gyms(page: 0))
        #expect(page.nextPage == nil && page.gyms.first?.sections == nil && page.gyms.first?.map == nil)
        let (other, _) = Samples.turns([(200, Samples.answer)])
        let answer = try #require(try await other.boulder(Samples.boulder, in: Samples.gym))
        let detail = answer.detail
        #expect(detail.grade == nil && detail.holdColor == nil && detail.setOn == nil && detail.rule == nil)
        #expect(!detail.mayTakePart && !detail.addedByMe && detail.addedBy == nil && detail.logs.isEmpty)
        let (mapless, _) = Samples.turns([(200, #"{"id":"\#(gym)","name":"H","address":"a","sections":[],"map":null}"#)])
        #expect(try await mapless.gym(Samples.gym)?.map == nil)
    }

    @Test func notThereIsNil() async throws {
        let (api, _) = Samples.turns([(404, "")])
        #expect(try await api.gyms(page: 0) == nil)
        #expect(try await api.section(Samples.cave, in: Samples.gym) == nil)
    }

    @Test func aBusyInstanceIsAskedOnceMore() async throws {
        var (api, base) = Samples.turns([(429, ""), (200, Samples.gymJSON)], headers: ["Retry-After": "60"])
        api.longestWait = 0.05
        #expect(try await api.gym(Samples.gym)?.name == "Hall")
        #expect(StubURLProtocol.recorded(for: base).count == 2)
    }

    @Test func busyTwiceAndAFailureAreThrown() async {
        var (busy, base) = Samples.turns([(429, "")])
        busy.longestWait = 0
        let waitless = busy
        await #expect(throws: APIError.status(429)) { try await waitless.gym(Samples.gym) }
        #expect(StubURLProtocol.recorded(for: base).count == 2)
        let (failing, once) = Samples.turns([(500, "")])
        await #expect(throws: APIError.status(500)) { try await failing.gym(Samples.gym) }
        #expect(StubURLProtocol.recorded(for: once).count == 1)
    }
}
