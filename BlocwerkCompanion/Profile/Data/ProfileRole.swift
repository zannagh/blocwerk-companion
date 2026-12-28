import Foundation

/// Only an admin is named under a name: every climber is a "User".
enum ProfileRole {
    static func isShown(_ role: String) -> Bool {
        role.lowercased() == "admin"
    }
}

extension UserProfile {
    var showsRole: Bool { ProfileRole.isShown(role) }
}

extension MeProfile {
    var showsRole: Bool { ProfileRole.isShown(role) }
}
