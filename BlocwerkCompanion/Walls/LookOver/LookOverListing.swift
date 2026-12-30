import Foundation

/// What the list shows and where, as the web's `LookOverListing`: the order of the first read and whether a boulder
/// used a finding's hold are kept, so an answered line stays where it was and in the view it was in.
struct LookOverListing {
    private(set) var findings: [LookOverFinding] = []
    private var order: [UUID] = []
    private var first: [UUID: LookOverFinding] = [:]
    private var onBoulders: Set<UUID> = []

    /// The kinds in the order they are worked through, as the web's `LookOverRules.Order`.
    private static let kindOrder: [LookOverKind] = [
        .replacedByOther, .notFound, .scanUnsure, .possiblyRemoved, .unsureMatch, .suspectedMove, .sameSpot,
        .matchedToHandPlaced, .handPlacedAmbiguous, .conflictingNew, .unsureLink, .other, .discardedDetection,
    ]

    mutating func take(_ loaded: [LookOverFinding]) {
        let new = loaded.filter { first[$0.id] == nil }
        let missing = LookOverGroups.missingOrder(new.filter(\.isMissing))
        order += (missing + new.filter { $0.isOpen && !$0.isMissing } + new.filter { !$0.isOpen }).map(\.id)
        for finding in new {
            first[finding.id] = finding
        }
        onBoulders.formUnion(loaded.filter { !$0.isUnused }.map(\.id))
        let byId = Dictionary(loaded.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        findings = order.compactMap { byId[$0] }
    }

    var hasBoulders: Bool {
        !listed(.onBoulders).isEmpty
    }

    /// Discarded detections are only under "All findings": hundreds per update, and no boulder's business.
    func listed(_ scope: LookOverScope) -> [LookOverFinding] {
        scope == .all ? findings : findings.filter { onBoulders.contains($0.id) && $0.kind != .discardedDetection }
    }

    func openCount(_ scope: LookOverScope) -> Int {
        listed(scope).count(where: \.countsAsOpen)
    }

    func sections(_ scope: LookOverScope, unsureLinks: Bool = false) -> [LookOverSection] {
        let listed = listed(scope)
        var sections: [LookOverSection] = []
        let missing = listed.filter(\.inMissingSection)
        if !missing.isEmpty {
            sections.append(LookOverSection(
                id: "missing", title: LookOverCopy.missingTitle, sub: "Not drawn on the wall until somebody says what became of them", findings: missing))
        }
        for kind in Self.kindOrder {
            let cards = listed.filter { !$0.inMissingSection && $0.kind == kind }
            if !cards.isEmpty {
                sections.append(section(kind, cards, scope: scope, unsureLinks: unsureLinks))
            }
        }
        guard scope == .all else {
            return sections
        }
        let actions = LookOverGroups.actions(findings, first: first, onBoulders: onBoulders, unsureLinks: unsureLinks)
        for at in sections.indices {
            let ids = Set(sections[at].findings.map(\.id))
            sections[at].actions = actions.filter { ids.isSuperset(of: $0.request.findingIds) }
        }
        return sections
    }

    private func section(
        _ kind: LookOverKind, _ cards: [LookOverFinding], scope: LookOverScope, unsureLinks: Bool
    ) -> LookOverSection {
        var section = LookOverSection(id: "\(kind)", title: LookOverCopy.groupTitle(kind), findings: cards)
        if kind == .discardedDetection {
            section.sub = LookOverCopy.leftOut(cards.count { $0.isOpen && !$0.countsAsOpen })
            return section
        }
        let all = findings.filter { !$0.inMissingSection && $0.kind == kind }
        section.sub = LookOverCopy.groupSub(
            onBoulders: all.count { onBoulders.contains($0.id) }, all: all.count, open: all.count(where: \.isOpen), scope: scope)
        let isSettled = kind == .unsureMatch || kind == .sameSpot || (kind == .unsureLink && unsureLinks)
        if scope == .onBoulders, isSettled, cards.count > 1 {
            section.actions = LookOverGroups.settle(kind, cards.filter(\.isOpen), scope: .onBoulders)
        }
        return section
    }
}
