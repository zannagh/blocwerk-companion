import Foundation
import Testing
@testable import Blocwerk

struct DeviceLinkTests {
    private let link = DeviceLink(
        instance: URL(string: "https://climb.example/wall")!,
        device: "Alex's iPhone+1",
        state: "state-123",
        pkce: PKCE(verifier: "dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk"))

    @Test func buildsTheConsentPageURL() throws {
        let parts = try #require(URLComponents(url: link.pageURL, resolvingAgainstBaseURL: false))
        let items = Dictionary(uniqueKeysWithValues: (parts.queryItems ?? []).map { ($0.name, $0.value ?? "") })

        #expect(parts.path == "/wall/device-link")
        #expect(items["state"] == "state-123")
        #expect(items["code_challenge"] == "E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM")
        #expect(items["code_challenge_method"] == "S256")
        #expect(items["redirect_uri"] == "blocwerk-companion://auth")
        #expect(items["device"] == "Alex's iPhone+1")
        #expect(parts.percentEncodedQuery?.contains("+") == false)
    }

    @Test func theSignupHintIsOnlyThereWhenAsked() throws {
        let plain = try #require(URLComponents(url: link.pageURL, resolvingAgainstBaseURL: false))
        #expect(plain.queryItems?.contains { $0.name == "signup" } == false)
        let wanted = DeviceLink(instance: link.instance, device: "Phone", signup: true)
        let parts = try #require(URLComponents(url: wanted.pageURL, resolvingAgainstBaseURL: false))
        #expect(parts.queryItems?.first { $0.name == "signup" }?.value == "1")
    }

    @Test func readsTheCodeFromAMatchingCallback() throws {
        let code = try link.code(from: URL(string: "blocwerk-companion://auth?code=abc&state=state-123")!)
        #expect(code == "abc")
    }

    @Test(arguments: [
        ("blocwerk-companion://auth?code=abc&state=other", DeviceLinkError.stateMismatch),
        ("blocwerk-companion://auth?code=abc", .stateMismatch),
        ("blocwerk-companion://auth?error=access_denied&state=other", .stateMismatch),
        ("blocwerk-companion://auth?error=access_denied&state=state-123", .cancelled),
        ("blocwerk-companion://auth?error=server_error&state=state-123", .refused("server_error")),
        ("blocwerk-companion://auth?state=state-123", .malformedCallback),
        ("evil://auth?code=abc&state=state-123", .malformedCallback),
        ("blocwerk-companion://other?code=abc&state=state-123", .malformedCallback),
    ])
    func refusesCallbacksThatDoNotAnswerThisRequest(callback: String, expected: DeviceLinkError) {
        #expect(throws: expected) {
            try link.code(from: URL(string: callback)!)
        }
    }

    @Test(arguments: [
        ("E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM", "1MM-SP7"),
        ("AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA", "1W0-771"),
    ])
    func derivesTheServersMatchCode(challenge: String, expected: String) {
        #expect(MatchCode.code(for: challenge) == expected)
    }

    @Test func theLinkShowsTheCodeOfItsChallenge() {
        #expect(link.matchCode == "1MM-SP7")
    }

    @Test func cancellingSaysNothing() {
        #expect(DeviceLinkError.cancelled.message == nil)
        #expect(DeviceLinkError.stateMismatch.message != nil)
    }
}
