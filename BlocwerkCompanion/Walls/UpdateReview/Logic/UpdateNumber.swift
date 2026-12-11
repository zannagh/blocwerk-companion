import Foundation

/// One headline number of what Apply does (the web's `RefreshFlow.Numbers`), marked when it needs attention.
struct UpdateNumber: Equatable, Identifiable, Sendable {
    let value: Int
    let label: String
    var attention = false

    var id: String {
        label
    }

    static func of(_ s: RefreshSummary) -> [UpdateNumber] {
        if let revision = s.fullRevision {
            return [
                UpdateNumber(value: revision.holdsCreated, label: "new holds"),
                UpdateNumber(value: revision.oldHoldsRetired, label: "old holds retired", attention: true),
                UpdateNumber(value: revision.bouldersArchived.count, label: "boulders archived", attention: true),
            ]
        }
        return [
            UpdateNumber(value: s.refound, label: "found again"),
            UpdateNumber(value: s.newHolds, label: "new"),
            UpdateNumber(value: s.keptInPlace, label: "not found", attention: s.keptInPlace > 0),
            UpdateNumber(value: s.replacedHolds, label: "replaced", attention: s.replacedHolds > 0),
            UpdateNumber(value: s.bouldersChanging, label: "boulders affected", attention: s.bouldersChanging > 0),
        ]
    }
}
