import Foundation

/// The fixture source's links.
struct FixtureLinks: Sendable {
    var pairs: [HoldLinkPair]
    let panelCount: Int
    var finalized = false

    var answer: HoldLinksResponse {
        HoldLinksResponse(
            panelCount: panelCount, linkCount: pairs.count, linksFinalized: finalized, pairs: pairs.map { [$0.a, $0.b] })
    }

    mutating func link(_ a: UUID, _ b: UUID) -> HoldLinksResponse {
        if !pairs.contains(where: { $0.joins(a, b) }) {
            pairs.append(HoldLinkPair(a: a, b: b))
        }
        return answer
    }

    mutating func unlink(_ a: UUID, _ b: UUID) -> HoldLinksResponse {
        pairs.removeAll { $0.joins(a, b) }
        return answer
    }

    mutating func finalize(_ value: Bool) -> HoldLinksResponse {
        finalized = value
        return answer
    }
}
