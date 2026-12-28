import Testing
@testable import Blocwerk

struct ProfileRoleTests {
    @Test func onlyAnAdminOrAModeratorIsNamed() {
        #expect(ProfileRole.isShown("Admin") && ProfileRole.isShown("Moderator") && ProfileRole.isShown("admin"))
        #expect(!ProfileRole.isShown("User") && !ProfileRole.isShown(""))
    }
}
