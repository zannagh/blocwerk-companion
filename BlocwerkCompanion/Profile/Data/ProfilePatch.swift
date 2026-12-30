import Foundation

/// The body of `PATCH /api/v1/me/profile`, as a merge patch: a field that is left out stays as it is, `null` clears
/// the display name and the home.
struct ProfilePatch: Encodable, Sendable {
    var displayName = PatchField<String>.absent
    var homeWall = PatchField<UUID>.absent
    /// Clears the wall, and the wall this. An older instance refuses a patch with it.
    var homeGym = PatchField<UUID>.absent
    var gradeScale: String?
    /// `gym` or `usual`. Only for an instance that sends it: an older one refuses the whole patch.
    var gymGrades: String?
    var notifications: [String: Bool]?
    var sharesInfoOnPublicWalls: Bool?
    /// Never sent together with the switch of the same place: the instance refuses that.
    var shownOnPublicWalls: ShownAs?
    var shownInGyms: ShownAs?
    /// An IANA name. Sent alone: an older instance refuses the whole patch.
    var timeZone: String?

    init(
        displayName: PatchField<String> = .absent, homeWall: PatchField<UUID> = .absent,
        homeGym: PatchField<UUID> = .absent, gradeScale: String? = nil, gymGrades: String? = nil,
        notifications: [String: Bool]? = nil,
        sharesInfoOnPublicWalls: Bool? = nil, shownOnPublicWalls: ShownAs? = nil, shownInGyms: ShownAs? = nil,
        timeZone: String? = nil
    ) {
        self.displayName = displayName
        self.homeWall = homeWall
        self.homeGym = homeGym
        self.gradeScale = gradeScale
        self.gymGrades = gymGrades
        self.notifications = notifications
        self.sharesInfoOnPublicWalls = sharesInfoOnPublicWalls
        self.shownOnPublicWalls = shownOnPublicWalls
        self.shownInGyms = shownInGyms
        self.timeZone = timeZone
    }

    private enum Keys: String, CodingKey {
        case displayName
        case homeWallId
        case homeGymId
        case gradeScale
        case gymGrades
        case notifications
        case sharesInfoOnPublicWalls
        case shownOnPublicWalls
        case shownInGyms
        case timeZone
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: Keys.self)
        try Self.encode(displayName, for: .displayName, in: &container)
        try Self.encode(homeWall, for: .homeWallId, in: &container)
        try Self.encode(homeGym, for: .homeGymId, in: &container)
        try container.encodeIfPresent(gradeScale, forKey: .gradeScale)
        try container.encodeIfPresent(gymGrades, forKey: .gymGrades)
        try container.encodeIfPresent(notifications, forKey: .notifications)
        try container.encodeIfPresent(sharesInfoOnPublicWalls, forKey: .sharesInfoOnPublicWalls)
        try container.encodeIfPresent(shownOnPublicWalls, forKey: .shownOnPublicWalls)
        try container.encodeIfPresent(shownInGyms, forKey: .shownInGyms)
        try container.encodeIfPresent(timeZone, forKey: .timeZone)
    }

    private static func encode<Value: Encodable>(
        _ field: PatchField<Value>, for key: Keys, in container: inout KeyedEncodingContainer<Keys>
    ) throws {
        switch field {
        case .absent: break
        case .clear: try container.encodeNil(forKey: key)
        case .set(let value): try container.encode(value, forKey: key)
        }
    }
}
