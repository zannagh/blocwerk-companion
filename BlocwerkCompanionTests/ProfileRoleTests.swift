import Testing
@testable import Blocwerk

struct ProfileRoleTests {
    @Test func onlyAnAdminIsNamed() {
        #expect(ProfileRole.isShown("Admin") && ProfileRole.isShown("admin"))
        #expect(!ProfileRole.isShown("User") && !ProfileRole.isShown("Moderator") && !ProfileRole.isShown(""))
    }
}
