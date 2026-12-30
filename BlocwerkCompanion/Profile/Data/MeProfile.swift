import Foundation

/// `GET` and `PATCH /api/v1/me/profile`: the identity card and the App preferences.
struct MeProfile: Codable, Equatable, Sendable {
    let id: UUID
    /// The name everyone sees: the custom display name, else the account name.
    let name: String
    /// The name from the sign-in provider, which "Reset" goes back to.
    let accountName: String
    let customDisplayName: String?
    /// `User`, `Admin` or `Guest`.
    let role: String
    let memberSince: Date
    /// `/api/users/{id}/avatar` (no key needed), or nil without a picture.
    let avatarUrl: String?
    let homeWallId: UUID?
    /// `font` or `v`.
    let gradeScale: String
    /// `gym` or `usual`: what gyms with grades of their own show; nil from an instance that does not say.
    var gymGrades: String? = nil
    /// Each push notification type by its wire name, true when the member receives it.
    let notifications: [String: Bool]
    /// An Apple ID is linked, so Sign in with Apple works for this account; nil from an instance that does not say.
    var appleLinked: Bool? = nil
    /// "Allow sharing my info on public walls": false until the person turns it on; nil from an instance that does not say.
    var sharesInfoOnPublicWalls: Bool? = nil
    /// What visitors of public walls see; nil from an instance that does not say, or an answer this app does not know.
    var shownOnPublicWalls: ShownAs? = nil
    /// The same for the sections of gyms.
    var shownInGyms: ShownAs? = nil
    /// The zone the instance counts this person's days in.
    var timeZone = ProfileTimeZone.unsupported
    /// The gym that is home; never set together with a wall.
    var homeGym = ProfileHomeGym.unsupported

    /// The names on the wire; `homeGym` keeps "no field" apart from "none".
    private enum CodingKeys: String, CodingKey {
        case id, name, accountName, customDisplayName, role, memberSince, avatarUrl, homeWallId, gradeScale, gymGrades, notifications
        case appleLinked, sharesInfoOnPublicWalls, shownOnPublicWalls, shownInGyms, timeZone
        case homeGym = "homeGymId"
    }

    var isAdmin: Bool {
        role == "Admin"
    }

    var prefersFontGrades: Bool {
        gradeScale != "v"
    }

    /// The public walls switch: only where the instance has it and does not say the answer itself.
    var showsSharingSwitch: Bool {
        sharesInfoOnPublicWalls != nil && shownOnPublicWalls == nil
    }

    /// The Profile's tab with the public walls card, whichever of the two this instance gets.
    var publicSharingSection: ProfileSection {
        shownOnPublicWalls == nil ? .app : .account
    }

    func receives(_ option: NotificationOption) -> Bool {
        notifications[option.rawValue] ?? true
    }

    /// This profile as it will be once `patch` is saved: what a toggle shows while its save is on the way.
    func applying(_ patch: ProfilePatch) -> MeProfile {
        let custom: String? = switch patch.displayName {
        case .absent: customDisplayName
        case .clear: nil
        case .set(let name): name
        }
        let home = home(after: patch)
        return MeProfile(
            id: id, name: custom ?? accountName, accountName: accountName, customDisplayName: custom, role: role,
            memberSince: memberSince, avatarUrl: avatarUrl, homeWallId: home.wallId, gradeScale: patch.gradeScale ?? gradeScale,
            gymGrades: patch.gymGrades ?? gymGrades,
            notifications: notifications.merging(patch.notifications ?? [:]) { $1 }, appleLinked: appleLinked,
            sharesInfoOnPublicWalls: patch.sharesInfoOnPublicWalls ?? sharesInfoOnPublicWalls,
            // Never the patch's answers: what others see changes only once the instance said so.
            shownOnPublicWalls: shownOnPublicWalls, shownInGyms: shownInGyms,
            timeZone: patch.timeZone.map(ProfileTimeZone.known) ?? timeZone, homeGym: home.gym)
    }
}
