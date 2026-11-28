import SwiftUI

/// What to know before climbing: the draft notice, the rule banners, and holds that are not drawn.
struct BoulderNotices: View {
    let boulder: BouldersDocumentBoulder
    let holds: BoulderHolds

    var body: some View {
        if boulder.isDraft {
            BWNotice(text: "This is a draft — it can't be climbed until it is published.")
        }
        if let colour = boulder.footColorOnly, !colour.isEmpty {
            let warning = holds.isSaved && !holds.colourRuleMatches ? " — no such holds on this wall" : ""
            BWNotice(
                text: "All \(HoldPalette.displayName(colour).lowercased()) holds may be used as footholds.\(warning)",
                kind: .info)
        }
        if boulder.noMatch {
            BWNotice(
                text: "No matching — you may not use two hands, or a hand and a foot, on the same hold.", kind: .info)
        }
        if let rule = boulder.customRule, !rule.isEmpty {
            BWNotice(text: rule, kind: .info)
        }
        if !holds.isSaved {
            BWNotice(text: "The holds of this boulder are not available.", kind: .info)
        } else if holds.missing > 0 {
            BWNotice(
                text: "\(holds.missing) of this boulder's \(holds.roles.count) holds are not on the wall as it is now, "
                    + "so they are not drawn.")
        }
    }
}
