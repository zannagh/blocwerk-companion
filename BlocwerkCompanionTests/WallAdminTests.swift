import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct WallAdminTests {
    private let wide = WallFixtureIDs.wide

    @Test func theStubStartsFromTheWallAndKeepsChanges() async throws {
        let reader = UUID()
        let stub = StubWallAdminService(source: FixtureWallDataSource(), readerId: reader)
        let settings = try await stub.settings(wide)
        #expect(settings.name == "Wide" && settings.panelCount == 2 && settings.myRole == .admin && settings.ownerId == reader)
        let changed = try await stub.change(wide, WallSettingsChange(angle: 30, underMaintenance: true))
        #expect(changed.angle == 30 && changed.underMaintenance && changed.name == "Wide")
        #expect(try await stub.settings(wide).angle == 30)
    }

    @Test func theStubRefusesLikeTheServer() async throws {
        let stub = StubWallAdminService(source: FixtureWallDataSource())
        await #expect(throws: WallAdminError.refused("Type the wall's name exactly to delete it.")) {
            try await stub.deleteWall(wide, confirmingName: "wide")
        }
        await #expect(throws: WallAdminError.self) { try await stub.leaveWall(wide, keepBetaVideos: true) }
        let rotated = try await stub.rotateInvite(wide)
        #expect(try await stub.rotateInvite(wide).token != rotated.token)
    }

    @Test func onlyTheOwnerDeletesAndTheNameIsTrimmed() async throws {
        let reader = UUID()
        let stub = StubWallAdminService(source: FixtureWallDataSource(), readerId: reader)
        let settings = try await stub.settings(wide)
        #expect(settings.isOwned(by: reader) && !settings.isOwned(by: UUID()) && !settings.isOwned(by: nil))
        try await stub.deleteWall(wide, confirmingName: "  Wide \n")
    }

    @Test func theModelShowsRefusalsAndGoesAwayAfterADelete() async {
        let model = WallAdminModel(wallId: wide)
        let stub = StubWallAdminService(source: FixtureWallDataSource())
        await model.loadSettings(stub)
        #expect(model.isAdmin)
        await model.deleteWall(stub, confirmingName: "Nope")
        #expect(model.failure == "Type the wall's name exactly to delete it." && !model.isGone)
        await model.deleteWall(stub, confirmingName: "Wide")
        #expect(model.isGone && model.failure == nil)
        await model.loadSettings(nil)
        #expect(model.failure == WallAdminError.notAvailable.errorDescription)
    }

    @Test func scanModeLocksOnceApplied() async throws {
        let model = WallAdminModel(wallId: wide)
        let stub = StubWallAdminService(source: FixtureWallDataSource())
        await model.loadScans(stub)
        let scans = try #require(model.scans)
        #expect(scans.mode == .scan && scans.canToggle && scans.scans.count == 2)
        await model.setScanMode(stub, on: false)
        #expect(model.scans?.mode == .panels)
        let locked = WallScanSettings(mode: .scan, canSwitchToPanels: false, scans: [], mayDeleteScans: false)
        #expect(!locked.canToggle)
        let received = try #require(scans.scans.first { $0.receivedAt != nil })
        await model.deleteScan(stub, received)
        #expect(model.scans?.scans.count == 1)
    }

    @Test func callsTheProposedRoutes() async throws {
        let (session, base) = StubURLProtocol.session { request in
            switch (request.httpMethod ?? "", request.url?.path() ?? "") {
            case ("PATCH", let path) where path.hasSuffix("/settings"):
                let json = #"{"name":"W","angle":20,"underMaintenance":false,"myRole":"Admin","ownerId":"6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a10","panelCount":1,"allowAnonymousKiosk":false,"allowKioskKeyboardShortcuts":false}"#
                return (200, Data(json.utf8))
            case ("POST", let path) where path.hasSuffix("/leave"), ("DELETE", let path) where path.contains("/members/"):
                return (204, Data())
            case ("PUT", let path) where path.hasSuffix("/photo"):
                return (200, Data(#"{"photoSha":"abc"}"#.utf8))
            case ("PUT", let path) where path.hasSuffix("/role"):
                return (400, Data(#"{"message":"The owner's role cannot be changed."}"#.utf8))
            default:
                return (404, Data())
            }
        }
        let admin = HTTPWallAdminService(client: APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_a"), session: session))
        let changed = try await admin.change(wide, WallSettingsChange(angle: 20))
        #expect(changed.angle == 20 && changed.myRole == .admin)
        let patch = try #require(StubURLProtocol.recorded(for: base).first)
        #expect(patch.url?.path() == "/api/v1/walls/\(WallPaths.id(wide))/settings")
        #expect(String(decoding: patch.httpBody ?? Data(), as: UTF8.self) == #"{"angle":20}"#)
        #expect(patch.value(forHTTPHeaderField: "Authorization") == "Bearer bwk_a")
        await #expect(throws: WallAdminError.refused("The owner's role cannot be changed.")) {
            try await admin.setRole(wide, userId: UUID(), role: .admin)
        }
        await #expect(throws: WallAdminError.notAvailable) { try await admin.scanSettings(wide) }
        await #expect(throws: WallAdminError.notAvailable) { try await admin.deleteWall(wide, confirmingName: "W") }
        let delete = try #require(StubURLProtocol.recorded(for: base).last)
        #expect(delete.httpMethod == "DELETE" && delete.url?.path() == "/api/v1/walls/\(WallPaths.id(wide))")
        #expect(String(decoding: delete.httpBody ?? Data(), as: UTF8.self) == #"{"confirmName":"W"}"#)
        let member = UUID()
        try await admin.removeMember(wide, userId: member)
        let removed = try #require(StubURLProtocol.recorded(for: base).last)
        #expect(removed.httpMethod == "DELETE" && removed.url?.path().hasSuffix("/members/\(WallPaths.id(member))") == true)
        try await admin.leaveWall(wide, keepBetaVideos: true)
        let left = try #require(StubURLProtocol.recorded(for: base).last)
        #expect(left.httpMethod == "POST" && left.url?.path() == "/api/v1/walls/\(WallPaths.id(wide))/leave")
        #expect(left.url?.query() == "deleteBetaVideos=false")
        let upload = UUID()
        #expect(try await admin.uploadPhoto(
            wide, data: Data([1, 2]), contentType: "image/jpeg", autoDetect: false, requestId: upload) == "abc")
        let photo = try #require(StubURLProtocol.recorded(for: base).last)
        #expect(photo.httpMethod == "PUT" && photo.url?.path() == "/api/v1/walls/\(WallPaths.id(wide))/photo")
        #expect(photo.url?.query() == "clientRequestId=\(WallPaths.id(upload))&autoDetect=false")
        #expect(photo.value(forHTTPHeaderField: "Content-Type") == "image/jpeg")
    }

    @Test func theGuestRoleIsSentAndReadByTheServersName() async throws {
        let (session, base) = StubURLProtocol.session { _ in (204, Data()) }
        let admin = HTTPWallAdminService(client: APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_a"), session: session))
        try await admin.setRole(wide, userId: UUID(), role: .guest)
        let sent = try #require(StubURLProtocol.recorded(for: base).last)
        #expect(String(decoding: sent.httpBody ?? Data(), as: UTF8.self) == #"{"role":"Guest"}"#)
        #expect(WallRole(rawValue: "Guest") == .guest && WallRole.guest.label == "Guest (read-only)")
    }

    @Test func aMemberListReadsTheHiddenMarkAndAnOlderServersListWithoutIt() throws {
        let json = #"[{"userId":"6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a10","name":"T","role":"Guest","isOwner":false,"joinedAt":"2026-11-29T10:00:00Z","isHidden":true},{"userId":"6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a11","name":"M","role":"Member","isOwner":false,"joinedAt":"2026-11-29T10:00:00Z"}]"#
        let members = try DocumentDecoder.decode([WallMember].self, from: Data(json.utf8))
        #expect(members.map(\.isHiddenAccount) == [true, false])
        #expect(members[0].badge == "Guest")
    }

    @Test func aPhotoOnlyForAWallWithoutOneAndUnder20MB() async throws {
        var bare = WallSettings(
            name: "W", description: nil, angle: 0, underMaintenance: false, myRole: .admin, ownerId: UUID(),
            photoSha: nil, panelCount: 0, allowAnonymousKiosk: false, allowKioskKeyboardShortcuts: false)
        #expect(bare.canAddPhoto)
        bare.photoSha = "abc"
        #expect(!bare.canAddPhoto)
        bare.photoSha = nil
        bare.panelCount = 2
        #expect(!bare.canAddPhoto)
        let model = WallAdminModel(wallId: wide)
        await model.uploadPhoto(nil, data: Data(count: WallSettings.photoLimit + 1), contentType: "image/jpeg")
        #expect(model.failure == "The photo is larger than 20 MB. Choose a smaller one.")
    }

    @Test func wordsFollowTheWeb() {
        #expect(WallAngleLabel.text(0) == "vertical" && WallAngleLabel.text(14) == "slab-ish")
        #expect(WallAngleLabel.text(40) == "overhang" && WallAngleLabel.text(90) == "roof")
        let scan = WallScanSummary(
            scanId: UUID(), createdAt: Date(timeIntervalSince1970: 1_795_000_000), receivedAt: nil, stage: nil,
            deviceModel: nil, totalBytes: 5 * 1024 * 1024, synthetic: false)
        #expect(scan.line.hasPrefix("Scan of ") && scan.line.hasSuffix(" · device · 5 MB: Uploading"))
    }
}
