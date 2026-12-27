import Testing

@testable import Blocwerk

/// The pill's words, and who sees a signed-out visitor's buttons.
struct VisitorActionTests {
    private static let words: [(VisitorAction, String)] = [
        (.log, "log this climb"),
        (.comment, "comment"),
        (.vote, "vote on the grade"),
        (.rate, "rate this boulder"),
        (.video, "add a beta video"),
        (.save, "save this boulder"),
        (.style, "say what it is like"),
    ]

    @Test func everyActionHasItsWords() {
        #expect(Self.words.map(\.0) == VisitorAction.allCases)
        for (action, words) in Self.words {
            #expect(VisitorAction.text(action, onWall: false) == "Create an account or sign in to \(words).")
        }
    }

    @Test func aPublicWallAddsThatItsAdminsLetYouIn() {
        for (action, words) in Self.words {
            let text = "Create an account or sign in to \(words). The wall's admins then let you in."
            #expect(VisitorAction.text(action, onWall: true) == text)
        }
    }

    @Test func onlyASignedOutReaderOfAPageWithThePillGetsTheButtons() {
        #expect(VisitorBoulderButtons.offers(isSignedIn: false, canAsk: true, isDraft: false))
        #expect(!VisitorBoulderButtons.offers(isSignedIn: true, canAsk: true, isDraft: false))
        #expect(!VisitorBoulderButtons.offers(isSignedIn: false, canAsk: false, isDraft: false))
        #expect(!VisitorBoulderButtons.offers(isSignedIn: false, canAsk: true, isDraft: true))
    }
}
