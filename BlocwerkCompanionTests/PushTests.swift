import Foundation
import Testing
@testable import Blocwerk

/// Push notifications on the app side: the token routes, when the token is sent again, the in-app offer's timing, and
/// where a tapped notification leads. No real APNs.
@MainActor
struct PushTests {
    private let defaults = UserDefaults(suiteName: "PushTests-\(UUID().uuidString)")!
    private let instance = URL(string: "https://push.test")!

    @Test func registersTheTokenWithItsEnvironmentAndInstance() async throws {
        let (session, base) = StubURLProtocol.session { _ in (204, Data()) }
        let client = APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_abc"), session: session)

        try await client.registerPushToken("abcd", environment: .sandbox, instance: instance)

        let request = try #require(StubURLProtocol.recorded(for: base).first)
        #expect(request.httpMethod == "PUT")
        #expect(request.url?.path() == "/api/v1/me/devices/apns")
        let body = try JSONSerialization.jsonObject(with: try #require(request.httpBody)) as? [String: String]
        #expect(body == ["token": "abcd", "environment": "sandbox", "instanceUrl": "https://push.test"])
    }

    @Test func unregistersWithADelete() async throws {
        let (session, base) = StubURLProtocol.session { _ in (204, Data()) }
        let client = APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_abc"), session: session)

        try await client.unregisterPushToken()

        let request = try #require(StubURLProtocol.recorded(for: base).first)
        #expect(request.httpMethod == "DELETE")
        #expect(request.url?.path() == "/api/v1/me/devices/apns")
    }

    @Test func theTokenIsLowercaseHex() {
        #expect(PushToken.hex(Data([0x00, 0xAB, 0x0F, 0xFF])) == "00ab0fff")
    }

    @Test func theTokenGoesAgainOnlyWhenTokenOrKeyChangedOrAWeekPassed() {
        let memory = PushRegistrationMemory(defaults: defaults)
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        #expect(memory.needsSend(instance: instance, token: "a", keyTag: "k", now: now))

        memory.remember(instance: instance, token: "a", keyTag: "k", now: now)

        #expect(!memory.needsSend(instance: instance, token: "a", keyTag: "k", now: now.addingTimeInterval(3600)))
        #expect(memory.needsSend(instance: instance, token: "b", keyTag: "k", now: now))
        #expect(memory.needsSend(instance: instance, token: "a", keyTag: "other", now: now))
        #expect(memory.needsSend(instance: instance, token: "a", keyTag: "k", now: now.addingTimeInterval(PushRegistrationMemory.resendAfter)))
        memory.forget(instance: instance)
        #expect(memory.needsSend(instance: instance, token: "a", keyTag: "k", now: now))
    }

    @Test func syncSendsOnceAndOnlyWhileOn() async throws {
        let (session, base) = StubURLProtocol.session { _ in (204, Data()) }
        let client = APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_abc"), session: session)
        let push = PushCenter(defaults: defaults)
        push.memory = PushRegistrationMemory(defaults: defaults)
        push.token = "abcd"

        await push.sync(client: client, instance: base, keyTag: "k")
        #expect(StubURLProtocol.recorded(for: base).isEmpty)

        push.authorization = .authorized
        await push.sync(client: client, instance: base, keyTag: "k")
        await push.sync(client: client, instance: base, keyTag: "k")
        #expect(StubURLProtocol.recorded(for: base).count == 1)

        push.isOffOnThisDevice = true
        await push.sync(client: client, instance: base, keyTag: "new")
        #expect(StubURLProtocol.recorded(for: base).count == 1)
    }

    @Test func aFailedSendIsTriedAgainNextTime() async throws {
        let (session, base) = StubURLProtocol.session { _ in (500, Data()) }
        let client = APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_abc"), session: session)
        let push = PushCenter(defaults: defaults)
        push.memory = PushRegistrationMemory(defaults: defaults)
        push.token = "abcd"
        push.authorization = .authorized

        await push.sync(client: client, instance: base, keyTag: "k")
        await push.sync(client: client, instance: base, keyTag: "k")

        #expect(StubURLProtocol.recorded(for: base).count == 2)
    }

    @Test func theOfferWaitsForTheFirstAskAndTwoWeeksAfterNotNow() {
        let policy = PushPromptPolicy(defaults: defaults)
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        #expect(policy.shouldOffer(systemNotAskedYet: true, now: now))
        #expect(!policy.shouldOffer(systemNotAskedYet: false, now: now))

        policy.notNow(at: now)

        #expect(!policy.shouldOffer(systemNotAskedYet: true, now: now.addingTimeInterval(13 * 24 * 3600)))
        #expect(policy.shouldOffer(systemNotAskedYet: true, now: now.addingTimeInterval(PushPromptPolicy.waitAfterNotNow)))
    }

    @Test func onlyACommentASendOrANewBoulderOffersNotifications() {
        #expect(MarkAction.addComment(text: "nice", requestId: UUID()).offersNotifications)
        #expect(MarkAction.logAttempt(type: .send, requestId: UUID(), at: .now).offersNotifications)
        #expect(MarkAction.logAttempt(type: .flash, requestId: UUID(), at: .now).offersNotifications)
        #expect(!MarkAction.logAttempt(type: .attempt, requestId: UUID(), at: .now).offersNotifications)
        #expect(!MarkAction.setFavorite(true).offersNotifications)
        #expect(!MarkAction.setRating(stars: 4).offersNotifications)
    }

    @Test func aTapOpensThePathOnTheInstanceItCameFrom() {
        let other = URL(string: "https://other.test")!
        let url = NotificationTap.url(path: "/walls/1/boulders/2", instance: "https://other.test", active: instance, known: [instance, other])
        #expect(url?.absoluteString == "https://other.test/walls/1/boulders/2")
    }

    @Test func aTapWithoutAnInstanceUsesTheActiveOne() {
        let fromNone = NotificationTap.url(path: "/walls/1", instance: nil, active: instance, known: [instance])
        let fromEmpty = NotificationTap.url(path: "/walls/1", instance: "", active: instance, known: [instance])
        #expect(fromNone?.absoluteString == "https://push.test/walls/1")
        #expect(fromEmpty?.absoluteString == "https://push.test/walls/1")
    }

    @Test func aTapWithABadlyEncodedQueryOpensItsPage() {
        let url = NotificationTap.url(path: "/walls/1?a=b c#part", instance: nil, active: instance, known: [instance])
        #expect(url?.absoluteString == "https://push.test/walls/1?a=b%20c")
    }

    @Test func aTapFromAnUnknownInstanceOpensNothing() {
        #expect(NotificationTap.url(path: "/walls/1", instance: "https://evil.test", active: instance, known: [instance]) == nil)
        #expect(NotificationTap.url(path: "/walls/1", instance: "http://push.test", active: instance, known: [instance]) == nil)
        #expect(NotificationTap.url(path: "/walls/1", instance: "not a url", active: instance, known: [instance]) == nil)
    }

    @Test func aTapIsKeptAsSentUntilTheInstancesAreKnown() {
        let push = PushCenter(defaults: defaults)

        push.open(path: "/walls/1", instance: "https://push.test")

        #expect(push.tapped == TappedNotification(path: "/walls/1", instance: "https://push.test"))
    }

    @Test func aTapWithoutAPathOrWithAnotherHostOpensNothing() {
        #expect(NotificationTap.url(path: nil, instance: nil, active: instance, known: [instance]) == nil)
        #expect(NotificationTap.url(path: "//evil.test/x", instance: nil, active: instance, known: [instance]) == nil)
        #expect(NotificationTap.url(path: "https://evil.test/x", instance: nil, active: instance, known: [instance]) == nil)
        #expect(NotificationTap.url(path: "/walls/1", instance: nil, active: nil, known: []) == nil)
    }
}
