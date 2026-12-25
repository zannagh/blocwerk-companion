import Foundation

/// The look-over's findings one at a time, as the web's deck: the open ones, those used by boulders first, filtered by
/// their chip; and what each takes here. "All" is what counts as open; the detections that were probably left out
/// rightly come under a chip of their own.
struct LookOverDeck: Equatable, Sendable {
    var findings: [LookOverFinding]
    /// The chip shown; nil shows every finding that counts as open.
    var chip: String?

    var open: [LookOverFinding] {
        findings.filter(\.isOpen).enumerated()
            .sorted { (rank($0.element), $0.offset) < (rank($1.element), $1.offset) }
            .map(\.element)
    }

    private func rank(_ finding: LookOverFinding) -> Int {
        !finding.countsAsOpen ? 2 : finding.boulders.isEmpty ? 1 : 0
    }

    /// With more than one group, and when something is left out of "All": its chip is the only way to it.
    var showsChips: Bool {
        chips.count > 1 || open.contains { !$0.countsAsOpen }
    }

    /// How many "All" shows.
    var countedOpen: Int {
        open.count(where: \.countsAsOpen)
    }

    /// The chips with how many are open under each, in the order they first come up.
    var chips: [(title: String, count: Int)] {
        open.reduce(into: [(title: String, count: Int)]()) { chips, finding in
            let title = LookOverCardCopy.chip(finding)
            if let at = chips.firstIndex(where: { $0.title == title }) {
                chips[at].count += 1
            } else {
                chips.append((title, 1))
            }
        }
    }

    var queue: [LookOverFinding] {
        guard let chip else {
            return open.filter(\.countsAsOpen)
        }
        return open.filter { LookOverCardCopy.chip($0) == chip }
    }

    func finding(_ id: UUID) -> LookOverFinding? {
        findings.first { $0.id == id }
    }

    /// The answers this finding takes here, in the web card's order.
    static func buttons(_ f: LookOverFinding) -> [LookOverAnswerKind] {
        LookOverAnswerKind.buttonOrder.filter { f.details.answers.contains($0) }
    }

    /// The finding also takes an answer that points at the photo, which is on the web.
    static func needsPhoto(_ f: LookOverFinding) -> Bool {
        f.details.answers.contains(.reassign) || f.details.answers.contains(.moved)
    }

    /// The pictures of a finding: before the update, now, and the 3D texture when it has one.
    static func pictures(_ f: LookOverFinding) -> [ReviewPicture] {
        var pictures: [ReviewPicture] = []
        if f.details.hasOld {
            pictures.append(ReviewPicture(view: .old, caption: "Before the update"))
        }
        pictures.append(ReviewPicture(view: .new, caption: "Now"))
        if f.details.hasModel {
            pictures.append(ReviewPicture(view: .model, caption: "3D texture"))
        }
        return pictures
    }
}
