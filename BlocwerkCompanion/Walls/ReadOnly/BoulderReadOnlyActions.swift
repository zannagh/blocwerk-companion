import SwiftUI

/// The boulder page's middle for a read-only reader: the rules and the rating as everyone sees them. A signed-out
/// visitor also gets the climber's buttons, which ask for an account (`VisitorBoulderButtons`); a draft has none.
struct BoulderReadOnlyActions: View {
    let boulder: BouldersDocumentBoulder

    @Environment(\.wallDataSource) private var source

    var body: some View {
        button(.ascent)
        button(.vote)
        BoulderRuleChips(boulder: boulder)
        button(.saves)
        BoulderRatingCard(stats: boulder.stats) {
            button(.rating)
        }
        // A public wall has it under its clips (`PublicVisitorSections`); the demo wall has none.
        if !(source is PublicWallDataSource) {
            button(.video)
        }
    }

    private func button(_ part: VisitorBoulderPart) -> VisitorBoulderButtons {
        VisitorBoulderButtons(part: part, isDraft: boulder.isDraft)
    }
}
