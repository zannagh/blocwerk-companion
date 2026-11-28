import Foundation
import Synchronization
import Testing
@testable import Blocwerk

@MainActor
struct ProfileTests {
    private let json = """
    {"id":"00000000-0000-0000-0000-00000000b10c","name":"Alex","accountName":"Alex Climber","customDisplayName":"Alex",
    "role":"Admin","memberSince":"2025-01-01T00:00:00.1234567+00:00","avatarUrl":"/api/users/00000000-0000-0000-0000-00000000b10c/avatar",
    "homeWallId":null,"gradeScale":"v","notifications":{"BoulderAdded":false,"MemberJoined":true}}
    """

    private func body(_ patch: ProfilePatch) throws -> [String: Any] {
        try #require(try JSONSerialization.jsonObject(with: JSONEncoder().encode(patch)) as? [String: Any])
    }

    @Test func decodesTheProfile() throws {
        let profile = try DocumentDecoder.decode(MeProfile.self, from: Data(json.utf8))
        #expect(profile.name == "Alex")
        #expect(profile.accountName == "Alex Climber")
        #expect(profile.isAdmin)
        #expect(!profile.prefersFontGrades)
        #expect(profile.homeWallId == nil)
        #expect(profile.receives(.memberJoined))
        #expect(!profile.receives(.boulderAdded))
        #expect(profile.receives(.wallModelReady))  // a type the instance did not list is on
    }

    @Test func aMergePatchLeavesOutWhatItDoesNotChange() throws {
        #expect(try body(ProfilePatch()).isEmpty)
        let sent = try body(ProfilePatch(gradeScale: "font", notifications: ["BoulderAdded": false]))
        #expect(sent["gradeScale"] as? String == "font")
        #expect((sent["notifications"] as? [String: Bool]) == ["BoulderAdded": false])
        #expect(sent["displayName"] == nil)
        #expect(sent["homeWallId"] == nil)
    }

    @Test func nullClearsTheDisplayNameAndTheHomeWall() throws {
        let sent = try body(ProfilePatch(displayName: .clear, homeWall: .clear))
        #expect(sent["displayName"] is NSNull)
        #expect(sent["homeWallId"] is NSNull)
        let wall = UUID()
        let set = try body(ProfilePatch(displayName: .set("Al"), homeWall: .set(wall)))
        #expect(set["displayName"] as? String == "Al")
        #expect(set["homeWallId"] as? String == wall.uuidString)
    }

    @Test func theServiceSendsAPatchAndReadsTheWholeProfile() async throws {
        let (session, base) = StubURLProtocol.session { _ in (200, Data(json.utf8)) }
        let client = APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_abc"), session: session)
        let updated = try await APIProfileService(client: client).update(ProfilePatch(gradeScale: "v"))
        #expect(updated.gradeScale == "v")
        let request = try #require(StubURLProtocol.recorded(for: base).first)
        #expect(request.httpMethod == "PATCH")
        #expect(request.url?.path() == "/api/v1/me/profile")
        #expect(request.value(forHTTPHeaderField: "Content-Type") == "application/json")
    }

    @Test func loadsTheProfileAndTheWalls() async {
        let model = ProfileViewModel(service: FixtureProfileService())
        await model.load()
        #expect(model.profile?.name == "Alex Climber")
        #expect(model.walls.count == 2)
    }

    @Test func preferencesSaveAtOnce() async throws {
        let model = ProfileViewModel(service: FixtureProfileService())
        await model.load()
        await model.setGradeScale(preferFont: false)
        await model.setNotification(.boulderAdded, enabled: false)
        await model.setHomeWall(nil)
        let profile = try #require(model.profile)
        #expect(profile.gradeScale == "v")
        #expect(!profile.receives(.boulderAdded))
        #expect(profile.homeWallId == nil)
        #expect(model.errors.isEmpty)
    }

    @Test func aBlankDisplayNameGoesBackToTheAccountName() async throws {
        let model = ProfileViewModel(service: FixtureProfileService())
        await model.load()
        await model.setDisplayName("  Al  ")
        #expect(model.profile?.name == "Al")
        #expect(model.profile?.customDisplayName == "Al")
        await model.setDisplayName("   ")
        #expect(model.profile?.name == "Alex Climber")
        #expect(model.profile?.customDisplayName == nil)
    }

    @Test func aRefusedSaveKeepsTheStoredValueAndSaysSo() async throws {
        let (session, base) = StubURLProtocol.session { request in
            request.httpMethod == "PATCH" ? (400, Data()) : (200, Data(json.utf8))
        }
        let service = APIProfileService(client: APIClient(baseURL: base, session: session))
        let model = ProfileViewModel(service: service)
        await model.load()
        await model.setGradeScale(preferFont: true)
        #expect(model.profile?.gradeScale == "v")
        #expect(model.errors[.gradeScale] == "Couldn't update your preferred grading system. Please try again.")
    }

    @Test func aRefusalWithItsOwnSentenceIsShownAsItIs() async throws {
        let sentence = "A display name cannot contain invisible or text-direction characters."
        let (session, base) = StubURLProtocol.session { request in
            request.httpMethod == "PATCH"
                ? (400, Data(#"{"message":"\#(sentence)"}"#.utf8)) : (200, Data(json.utf8))
        }
        let service = APIProfileService(client: APIClient(baseURL: base, session: session))
        let model = ProfileViewModel(service: service)
        await model.load()
        await model.setDisplayName("Alex\u{202E}")
        #expect(model.errors[.displayName] == sentence)
    }

    @Test func aPhotoTheInstanceRefusesShowsItsSentence() async throws {
        let (session, base) = StubURLProtocol.session { request in
            request.httpMethod == "PUT" ? (400, Data(#"{"message":"The body must be the image."}"#.utf8)) : (200, Data(json.utf8))
        }
        let service = APIProfileService(client: APIClient(baseURL: base, session: session))
        let model = ProfileViewModel(service: service)
        await model.load()
        await model.setAvatar(Data([1, 2, 3]))
        #expect(model.errors[.avatar] == "The body must be the image.")
    }

    @Test func aRefusalWithoutASentenceKeepsTheGenericOne() {
        #expect(RefusalMessage.read(from: Data()) == nil)
        #expect(RefusalMessage.read(from: Data(#"{"message":"  "}"#.utf8)) == nil)
        #expect(RefusalMessage.read(from: Data(#"{"message":"No."}"#.utf8)) == "No.")
    }

    @Test func anInstanceWithoutTheRouteSaysSo() async {
        let (session, base) = StubURLProtocol.session { _ in (404, Data()) }
        let model = ProfileViewModel(service: APIProfileService(client: APIClient(baseURL: base, session: session)))
        await model.load()
        guard case .failed(let message) = model.state else {
            Issue.record("not failed")
            return
        }
        #expect(message == "This instance cannot show your profile in the app yet.")
    }

    @Test func savesRunOneAfterTheOtherAndTheLastAnswerWins() async throws {
        let service = OrderedProfileService()
        let model = ProfileViewModel(service: service)
        await model.load()
        let first = Task { await model.setNotification(.boulderAdded, enabled: false) }
        await service.firstSaveStarted()
        let second = Task { await model.setNotification(.memberJoined, enabled: false) }
        while model.profile?.receives(.memberJoined) != false {
            await Task.yield()
        }
        // Both show at once, though neither answer is back.
        #expect(model.profile?.receives(.boulderAdded) == false)
        #expect(model.profile?.receives(.memberJoined) == false)
        service.releaseFirst()
        await first.value
        await second.value
        #expect(service.sent == ["BoulderAdded", "MemberJoined"])
        #expect(model.profile?.receives(.boulderAdded) == false)
        #expect(model.profile?.receives(.memberJoined) == false)
    }

    @Test func aRefusedToggleGoesBackToTheStoredValue() async throws {
        let (session, base) = StubURLProtocol.session { request in
            request.httpMethod == "PATCH" ? (400, Data()) : (200, Data(json.utf8))
        }
        let model = ProfileViewModel(service: APIProfileService(client: APIClient(baseURL: base, session: session)))
        await model.load()
        await model.setNotification(.memberJoined, enabled: false)
        #expect(model.profile?.receives(.memberJoined) == true)
    }
}

private final class OrderedProfileService: ProfileService, @unchecked Sendable {
    private let inner = FixtureProfileService()
    private let gate = AsyncGate()
    private let log = Mutex<[String]>([])
    var sent: [String] { log.withLock { $0 } }
    var cacheIdentity: String { "ordered" }
    func firstSaveStarted() async { await gate.requested() }
    func releaseFirst() { gate.release() }
    func profile() async throws -> MeProfile { try await inner.profile() }
    func walls() async throws -> [MeWall] { [] }
    func member(_ id: UUID, windowDays: Int, groupBy: String) async throws -> UserProfile? { nil }
    func update(_ patch: ProfilePatch) async throws -> MeProfile {
        let name = patch.notifications?.keys.first ?? ""
        let first = log.withLock { entries -> Bool in entries.append(name); return entries.count == 1 }
        if first {
            await gate.wait()
        }
        return try await inner.update(patch)
    }
}
