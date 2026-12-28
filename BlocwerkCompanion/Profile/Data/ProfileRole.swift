import Foundation

/// Only a role that says something is shown under a name: every climber is a "User".
enum ProfileRole {
    static func isShown(_ role: String) -> Bool {
        ["admin", "moderator"].contains(role.lowercased())
    }
}

extension UserProfile {
    var showsRole: Bool { ProfileRole.isShown(role) }
}

extension MeProfile {
    var showsRole: Bool { ProfileRole.isShown(role) }
}
