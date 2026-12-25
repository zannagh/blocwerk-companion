import Testing
@testable import Blocwerk

struct WallNameConfirmTests {
    @Test(arguments: [
        ("Pia's wall", "Pia's wall"), ("Pia\u{2019}s wall ", "Pia's wall"), ("Pia's wall", "Pia\u{2019}s wall"),
        ("\u{201C}The\u{201D} wall", "\"The\" wall"), ("\u{201E}Die\u{201C} Wand", "\"Die\" Wand"),
    ])
    func theKeyboardsOwnQuotesCount(_ typed: String, _ name: String) {
        #expect(typed.names(name))
    }

    @Test(arguments: ["", "pia's wall", "Pias wall", "Pia's"])
    func anythingElseDoesNot(_ typed: String) {
        #expect(!typed.names("Pia's wall"))
    }
}
