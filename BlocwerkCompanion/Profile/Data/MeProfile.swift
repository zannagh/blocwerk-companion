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
    /// Each push notification type by its wire name, true when the member receives it.
    let notifications: [String: Bool]

    var isAdmin: Bool {
        role == "Admin"
    }

    var prefersFontGrades: Bool {
        gradeScale != "v"
    }

    func receives(_ option: NotificationOption) -> Bool {
        notifications[option.rawValue] ?? true
    }
}
