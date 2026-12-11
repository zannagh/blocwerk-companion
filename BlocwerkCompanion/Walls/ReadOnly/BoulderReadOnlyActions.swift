import SwiftUI

/// The boulder page's middle for a read-only reader: the rules and the rating as everyone sees them, with "Sign in to
/// …" where a climber logs, keeps projects and rates.
struct BoulderReadOnlyActions: View {
    let boulder: BouldersDocumentBoulder

    var body: some View {
        if !boulder.isDraft {
            SignInPrompt(action: "log ticks")
        }
        BoulderRuleChips(boulder: boulder)
        BoulderRatingCard(stats: boulder.stats) {
            SignInPrompt(action: "rate", compact: true)
        }
    }
}
