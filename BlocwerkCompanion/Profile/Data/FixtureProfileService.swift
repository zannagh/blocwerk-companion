import Foundation

/// A sample profile for screenshots (`-bwProfileFixtures YES`): a patch is applied in memory, nothing is saved.
final class FixtureProfileService: ProfileService, @unchecked Sendable {
    static let wallId = UUID(uuidString: "6B1B0C2E-1111-4A6F-9C11-00000000A001")!

    private var current = MeProfile(
        id: UUID(uuidString: "00000000-0000-0000-0000-00000000B10C")!, name: "Alex Climber", accountName: "Alex Climber",
        customDisplayName: nil, role: DebugLaunch.profileIsAdmin ? "Admin" : "User", memberSince: Date(timeIntervalSince1970: 1_735_689_600), avatarUrl: nil,
        homeWallId: wallId, gradeScale: "font", gymGrades: "gym",
        notifications: Dictionary(uniqueKeysWithValues: NotificationOption.allCases.map { ($0.rawValue, $0 != .appOnline) }),
        appleLinked: false, shownOnPublicWalls: .madeUp, shownInGyms: .nothing,
        homeGym: DebugLaunch.tabSamples?.contains("gyms") == true ? .none : .unsupported)

    var cacheIdentity: String { "fixture" }

    func profile() async throws -> MeProfile {
        current
    }

    func update(_ patch: ProfilePatch) async throws -> MeProfile {
        let custom: String? = switch patch.displayName {
        case .absent: current.customDisplayName
        case .clear: nil
        case .set(let name): name.trimmingCharacters(in: .whitespaces).isEmpty ? nil : name
        }
        let home = current.home(after: patch)
        var next = MeProfile(
            id: current.id, name: custom ?? current.accountName, accountName: current.accountName,
            customDisplayName: custom, role: current.role, memberSince: current.memberSince, avatarUrl: current.avatarUrl,
            homeWallId: home.wallId, gradeScale: patch.gradeScale ?? current.gradeScale,
            gymGrades: patch.gymGrades ?? current.gymGrades,
            notifications: current.notifications.merging(patch.notifications ?? [:]) { $1 }, appleLinked: current.appleLinked)
        next.shownOnPublicWalls = patch.shownOnPublicWalls ?? current.shownOnPublicWalls
        next.shownInGyms = patch.shownInGyms ?? current.shownInGyms
        next.homeGym = home.gym
        current = next
        return current
    }

    func walls() async throws -> [MeWall] {
        [
            MeWall(id: Self.wallId, name: "Home Wall", memberCount: 4, hasPhoto: false, photoSha: nil),
            MeWall(id: DebugLaunch.sampleWallId, name: "Gym Boulder Room", memberCount: 12, hasPhoto: false, photoSha: nil),
        ]
    }

    func member(_ id: UUID, windowDays: Int, groupBy: String) async throws -> UserProfile? {
        var progression = ActivityFixtures.progression(now: .now)
        progression = Progression(
            boulderScore: progression.boulderScore, boulderGrade: progression.boulderGrade,
            trainingScore: progression.trainingScore, windowDays: windowDays, groupBy: groupBy,
            buckets: progression.buckets)
        return UserProfile(
            id: id, name: "Sam Sender", role: "User", memberSince: Date(timeIntervalSince1970: 1_717_200_000),
            avatarUrl: nil, progression: progression)
    }

    func setAvatar(_ image: Data, contentType: String) async throws -> MeProfile {
        replace(avatarUrl: "/api/users/\(current.id.uuidString.lowercased())/avatar")
    }

    func removeAvatar() async throws -> MeProfile {
        replace(avatarUrl: nil)
    }

    private func replace(avatarUrl: String?) -> MeProfile {
        var next = MeProfile(
            id: current.id, name: current.name, accountName: current.accountName, customDisplayName: current.customDisplayName,
            role: current.role, memberSince: current.memberSince, avatarUrl: avatarUrl, homeWallId: current.homeWallId,
            gradeScale: current.gradeScale, gymGrades: current.gymGrades, notifications: current.notifications, appleLinked: current.appleLinked)
        next.shownOnPublicWalls = current.shownOnPublicWalls
        next.shownInGyms = current.shownInGyms
        next.homeGym = current.homeGym
        current = next
        return current
    }

    func appleNonce() async throws -> String {
        "fixture-nonce"
    }

    func security() async throws -> AccountSecurity {
        AccountSecurity(
            email: "alex@example.com", emailVerified: true, hasPassword: true, loginUsername: "alex",
            totpEnabled: true, recoveryCodesLeft: 2, linkedProviders: ["Google"], manageUrl: "/profile?tab=account")
    }

    func linkApple(_ request: AppleLinkRequest) async throws {
        setAppleLinked(true)
    }

    func unlinkApple() async throws {
        setAppleLinked(false)
    }

    private func setAppleLinked(_ linked: Bool) {
        var copy = current
        copy.appleLinked = linked
        current = copy
    }
}
