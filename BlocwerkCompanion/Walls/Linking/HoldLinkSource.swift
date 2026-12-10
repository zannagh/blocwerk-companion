import Foundation
import Synchronization

/// Where the link tool reads the panels' holds and the wall's links, and writes links: the instance, or the fixtures in
/// debug screenshots. Every write answers the wall's links as they are after it.
struct HoldLinkSource: Sendable {
    let holds: @Sendable (UUID) async throws -> [PanelHold]
    let links: @Sendable () async throws -> HoldLinksResponse
    let link: @Sendable (UUID, UUID) async throws -> HoldLinksResponse
    let unlink: @Sendable (UUID, UUID) async throws -> HoldLinksResponse
    let finalize: @Sendable (Bool) async throws -> HoldLinksResponse

    static func instance(_ client: APIClient, wallId: UUID) -> HoldLinkSource {
        HoldLinkSource(
            holds: { try await client.panelHolds(wallId, panelId: $0) },
            links: { try await client.holdLinks(wallId) },
            link: { try await client.linkHolds(wallId, $0, $1) },
            unlink: { try await client.unlinkHolds(wallId, $0, $1) },
            finalize: { try await client.finalizeHoldLinks(wallId, $0) })
    }

    /// The fixtures' holds and links, kept in memory: linking, breaking and finalizing change only this copy.
    static func fixture(_ data: WallData, pairs: [[UUID]], panelCount: Int) -> HoldLinkSource {
        let state = Mutex(FixtureLinks(pairs: HoldLinkPair.from(pairs), panelCount: panelCount))
        let holds = data.holds?.holds ?? []
        return HoldLinkSource(
            holds: { panelId in holds.filter { $0.panelId == panelId && !$0.kept }.map(PanelHoldSource.panelHold) },
            links: { state.withLock { $0.answer } },
            link: { a, b in state.withLock { $0.link(a, b) } },
            unlink: { a, b in state.withLock { $0.unlink(a, b) } },
            finalize: { finalized in state.withLock { $0.finalize(finalized) } })
    }
}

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
