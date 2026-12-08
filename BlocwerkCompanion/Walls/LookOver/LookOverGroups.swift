import Foundation

/// The look-over's group actions from the findings, by the web list's rules (`LookOverListing`, `LookOverList`,
/// `LookOverMissingGroup`, `LookOverDiscardedBulk`): each lists exactly the findings its button counts.
enum LookOverGroups {
    static func actions(_ findings: [LookOverFinding]) -> [LookOverGroupAction] {
        missing(findings) + settle(findings) + discarded(findings)
    }

    private static func missing(_ findings: [LookOverFinding]) -> [LookOverGroupAction] {
        let missing = missingOrder(findings.filter(\.isMissing))
        var actions: [LookOverGroupAction] = []
        let covered = missing.filter { $0.covered && $0.otherHoldId != nil && $0.isUnused }
        if !covered.isEmpty {
            actions.append(LookOverGroupAction(
                section: LookOverCopy.missingTitle, label: LookOverCopy.bulkRemoveLabel(covered.count),
                question: LookOverCopy.bulkRemoveQuestion(covered.count), kind: .removeUnused,
                request: LookOverBulkRequest(findingIds: covered.map(\.id), onlyCovered: true), isDestructive: true))
        }
        let unchanged = missing.filter { $0.kind == .notFound && $0.looksUnchanged && $0.isUnused }
        if unchanged.count > 1 {
            actions.append(LookOverGroupAction(
                section: LookOverCopy.unchangedTitle(unchanged.count), label: LookOverCopy.unchangedKeepLabel(unchanged.count),
                question: LookOverCopy.unchangedKeepQuestion(unchanged.count), kind: .keepUnchanged,
                request: LookOverBulkRequest(findingIds: unchanged.map(\.id))))
        }
        for group in onOneNewHold(missing) {
            let ids = group.map(\.id)
            let title = "\(group.count) old holds lie on one new hold"
            actions.append(LookOverGroupAction(
                section: title, label: "Keep the \(group.count) old holds", question: LookOverCopy.onOneHoldKeepQuestion(group.count),
                kind: .settle, request: LookOverBulkRequest(findingIds: ids, kind: "SameSpot", onlyWithoutBoulders: true)))
            actions.append(LookOverGroupAction(
                section: title, label: "Remove the \(group.count) old holds", question: LookOverCopy.onOneHoldRemoveQuestion(group.count),
                kind: .removeUnused, request: LookOverBulkRequest(findingIds: ids), isDestructive: true))
        }
        return actions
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

    /// Per new hold, the open old holds on it that no boulder uses, from three on, in the order they are asked.
    static func onOneNewHold(_ missing: [LookOverFinding]) -> [[LookOverFinding]] {
        var groups: [UUID: [LookOverFinding]] = [:]
        var order: [UUID] = []
        for finding in missing where finding.kind == .sameSpot && finding.isUnused {
            guard let other = finding.otherHoldId else {
                continue
            }
            if groups[other] == nil {
                order.append(other)
            }
            groups[other, default: []].append(finding)
        }
        return order.compactMap { groups[$0] }.filter { $0.count >= 3 }
    }

    /// "Mark all as same hold" and "Keep both" for the cards of each kind, all of them or those no boulder uses.
    private static func settle(_ findings: [LookOverFinding]) -> [LookOverGroupAction] {
        let cards = findings.filter { !$0.inMissingSection && $0.kind != .discardedDetection }
        return [LookOverKind.unsureMatch, .sameSpot].flatMap { kind -> [LookOverGroupAction] in
            let open = cards.filter { $0.kind == kind && $0.isOpen }
            let unused = open.filter(\.isUnused)
            let section = LookOverCopy.groupTitle(kind)
            var actions: [LookOverGroupAction] = []
            if unused.count > 1, unused.count < open.count {
                actions.append(LookOverGroupAction(
                    section: section, label: LookOverCopy.bulkLabel(kind, unused.count, withoutBoulders: true),
                    question: LookOverCopy.bulkQuestion(kind, unused.count, withoutBoulders: true), kind: .settle,
                    request: LookOverBulkRequest(findingIds: unused.map(\.id), kind: kind.settleName, onlyWithoutBoulders: true)))
            }
            if open.count > 1 {
                actions.append(LookOverGroupAction(
                    section: section, label: LookOverCopy.bulkLabel(kind, open.count, withoutBoulders: false),
                    question: LookOverCopy.bulkQuestion(kind, open.count, withoutBoulders: false), kind: .settle,
                    request: LookOverBulkRequest(findingIds: open.map(\.id), kind: kind.settleName)))
            }
            return actions
        }
    }

    /// Add the sure detections that overlap no hold, or leave out every one a hold already covers.
    private static func discarded(_ findings: [LookOverFinding]) -> [LookOverGroupAction] {
        var actions: [LookOverGroupAction] = []
        let likely = findings.filter(\.isLikelyMissed)
        if likely.count > 1 {
            actions.append(LookOverGroupAction(
                section: LookOverCopy.discardedTitle, label: LookOverCopy.addAllLabel(likely.count),
                question: LookOverCopy.addAllQuestion(likely.count), kind: .addDetections,
                request: LookOverBulkRequest(findingIds: likely.map(\.id))))
        }
        let duplicates = findings.filter(\.isProbablyDuplicate)
        if duplicates.count > 1 {
            actions.append(LookOverGroupAction(
                section: LookOverCopy.discardedTitle, label: "Not a hold for all \(duplicates.count)",
                question: LookOverCopy.notHoldsQuestion(duplicates.count), kind: .settle,
                request: LookOverBulkRequest(findingIds: duplicates.map(\.id), kind: "DiscardedDetection")))
        }
        return actions
    }
}
