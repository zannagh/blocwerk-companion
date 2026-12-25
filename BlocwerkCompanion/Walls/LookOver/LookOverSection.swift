import Foundation

/// One section of the list: its head, its group buttons and its lines.
struct LookOverSection: Identifiable {
    /// Its kind, or "missing": two kinds can share a title.
    let id: String
    let title: String
    var sub: String?
    let findings: [LookOverFinding]
    var actions: [LookOverGroupAction] = []

    var openCount: Int {
        findings.count(where: \.countsAsOpen)
    }

    /// "N open" or "all answered"; nil while only findings that do not count are open.
    var pill: String? {
        if openCount > 0 {
            return "\(openCount) open"
        }
        return findings.contains(where: \.isOpen) ? nil : "all answered"
    }
}
