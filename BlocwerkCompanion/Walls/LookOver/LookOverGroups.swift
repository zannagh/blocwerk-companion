import Foundation

/// The look-over's group actions from the findings, by the web list's rules (`LookOverListing`, `LookOverList`,
/// `LookOverMissingGroup`, `LookOverDiscardedBulk`). A button lists exactly the open findings it counts, and stays
/// until none of its group is open: the group, answered ones included, decides whether it is offered at all.
enum LookOverGroups {
    /// `first` is each finding as first read, which says what an answered one was; `onBoulders` are those a boulder
    /// used at any read. `unsureLinks` says that the instance settles those all at once too.
    static func actions(
        _ findings: [LookOverFinding], first: [UUID: LookOverFinding] = [:], onBoulders: Set<UUID> = [],
        unsureLinks: Bool = false
    ) -> [LookOverGroupAction] {
        let all = findings.map { LookOverGroupMember(now: $0, first: first[$0.id], wasUsed: onBoulders.contains($0.id)) }
        let kinds: [LookOverKind] = [.unsureMatch, .sameSpot] + (unsureLinks ? [.unsureLink] : [])
        return missing(all) + settle(all, kinds: kinds) + discarded(all)
    }

    private static func missing(_ all: [LookOverGroupMember]) -> [LookOverGroupAction] {
        let missing = all.filter(\.basis.inMissingSection)
        var actions: [LookOverGroupAction] = []
        let covered = openInOrder(missing.filter { $0.basis.covered && $0.basis.otherHoldId != nil && $0.isUnused })
        if !covered.isEmpty {
            actions.append(LookOverGroupAction(
                section: LookOverCopy.missingTitle, label: LookOverCopy.bulkRemoveLabel(covered.count),
                question: LookOverCopy.bulkRemoveQuestion(covered.count), kind: .removeUnused,
                request: LookOverBulkRequest(findingIds: covered.map(\.id), onlyCovered: true), isDestructive: true))
        }
        let unchanged = missing.filter { $0.basis.kind == .notFound && $0.basis.looksUnchanged && $0.isUnused }
        let kept = openInOrder(unchanged)
        if unchanged.count > 1, !kept.isEmpty {
            actions.append(LookOverGroupAction(
                section: LookOverCopy.unchangedTitle(kept.count), label: LookOverCopy.unchangedKeepLabel(kept.count),
                question: LookOverCopy.unchangedKeepQuestion(kept.count), kind: .keepUnchanged,
                request: LookOverBulkRequest(findingIds: kept.map(\.id))))
        }
        return actions + onOneNewHold(missing).flatMap(pileActions)
    }

    private static func pileActions(_ pile: [LookOverFinding]) -> [LookOverGroupAction] {
        let count = pile.count
        let ids = pile.map(\.id)
        let title = LookOverCopy.onOneHoldTitle(count)
        return [
            LookOverGroupAction(
                section: title, label: LookOverCopy.onOneHoldKeepLabel(count), question: LookOverCopy.onOneHoldKeepQuestion(count),
                kind: .settle, request: LookOverBulkRequest(findingIds: ids, kind: "SameSpot", onlyWithoutBoulders: true)),
            LookOverGroupAction(
                section: title, label: LookOverCopy.onOneHoldRemoveLabel(count), question: LookOverCopy.onOneHoldRemoveQuestion(count),
                kind: .removeUnused, request: LookOverBulkRequest(findingIds: ids), isDestructive: true),
        ]
    }

    /// The web's order for the holds the update could not find: what boulders use (most first), then what lies under a
    /// new hold, then along each photo row by row (eight rows a photo), so neighbours follow each other. Photos follow
    /// each other by id, as on the web; their order among each other may differ (the web compares ids as bytes).
    static func missingOrder(_ missing: [LookOverFinding]) -> [LookOverFinding] {
        missing.sorted { a, b in
            if a.boulders.count != b.boulders.count {
                return a.boulders.count > b.boulders.count
            }
            if a.covered != b.covered {
                return a.covered
            }
            let (panelA, panelB) = (a.panelId?.uuidString ?? "", b.panelId?.uuidString ?? "")
            if panelA != panelB {
                return panelA < panelB
            }
            let (rowA, rowB) = ((a.spotY * 8).rounded(.down), (b.spotY * 8).rounded(.down))
            return rowA != rowB ? rowA < rowB : a.spotX < b.spotX
        }
    }

    private static func openInOrder(_ members: [LookOverGroupMember]) -> [LookOverFinding] {
        missingOrder(members.map(\.now).filter(\.isOpen))
    }

    /// Per new hold that three or more old holds no boulder uses lie on, the open ones, in the order they are asked.
    private static func onOneNewHold(_ missing: [LookOverGroupMember]) -> [[LookOverFinding]] {
        var piles: [UUID: [LookOverGroupMember]] = [:]
        var order: [UUID] = []
        for member in missing where member.basis.kind == .sameSpot && member.isUnused {
            guard let other = member.basis.otherHoldId else {
                continue
            }
            if piles[other] == nil {
                order.append(other)
            }
            piles[other, default: []].append(member)
        }
        return order.compactMap { piles[$0] }.filter { $0.count >= 3 }.map(openInOrder).filter { !$0.isEmpty }
    }

    /// "Mark all as same hold" and "Keep both" for the cards of each kind, all of them or those no boulder uses.
    private static func settle(_ all: [LookOverGroupMember], kinds: [LookOverKind]) -> [LookOverGroupAction] {
        kinds.flatMap { kind -> [LookOverGroupAction] in
            let cards = all.filter { !$0.basis.inMissingSection && $0.basis.kind == kind }
            let unused = cards.filter(\.isUnused)
            var actions: [LookOverGroupAction] = []
            if unused.count > 1, unused.count < cards.count {
                actions += settle(kind, unused.map(\.now).filter(\.isOpen), scope: .withoutBoulders)
            }
            if cards.count > 1 {
                actions += settle(kind, cards.map(\.now).filter(\.isOpen), scope: .all)
            }
            return actions
        }
    }

    /// One "settle all" button for exactly these open findings; none for none.
    static func settle(_ kind: LookOverKind, _ open: [LookOverFinding], scope: LookOverBulkScope) -> [LookOverGroupAction] {
        guard !open.isEmpty else {
            return []
        }
        return [LookOverGroupAction(
            section: LookOverCopy.groupTitle(kind), label: LookOverCopy.bulkLabel(kind, open.count, scope: scope),
            question: LookOverCopy.bulkQuestion(kind, open.count, scope: scope), kind: .settle,
            request: LookOverBulkRequest(
                findingIds: open.map(\.id), kind: kind.settleName, onlyWithoutBoulders: scope == .withoutBoulders))]
    }

    /// Add the sure detections that overlap no hold, or leave out every one a hold already covers.
    private static func discarded(_ all: [LookOverGroupMember]) -> [LookOverGroupAction] {
        var actions: [LookOverGroupAction] = []
        let sure = all.filter(\.basis.looksMissed)
        let likely = sure.map(\.now).filter(\.isOpen)
        if sure.count > 1, !likely.isEmpty {
            actions.append(LookOverGroupAction(
                section: LookOverCopy.discardedTitle, label: LookOverCopy.addAllLabel(likely.count),
                question: LookOverCopy.addAllQuestion(likely.count), kind: .addDetections,
                request: LookOverBulkRequest(findingIds: likely.map(\.id))))
        }
        let covered = all.filter { $0.basis.kind == .discardedDetection && $0.basis.overlap >= 0.5 }
        let duplicates = covered.map(\.now).filter(\.isOpen)
        if covered.count > 1, !duplicates.isEmpty {
            actions.append(LookOverGroupAction(
                section: LookOverCopy.discardedTitle, label: LookOverCopy.notHoldsLabel(duplicates.count),
                question: LookOverCopy.notHoldsQuestion(duplicates.count), kind: .settle,
                request: LookOverBulkRequest(findingIds: duplicates.map(\.id), kind: "DiscardedDetection")))
        }
        return actions
    }
}
