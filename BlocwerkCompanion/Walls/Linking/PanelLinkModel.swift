import Foundation
import Observation

/// The "link holds across panels" tool, as on the web: two live panels side by side, a hold picked on each, then
/// "Link hold"; the links between the two shown panels can be shown and broken, and the reminder finalized or shown
/// again. Every write answers the wall's links, which the tool takes as they are.
@MainActor
@Observable
final class PanelLinkModel {
    enum Side {
        case left
        case right
    }

    /// The wall's live panels, in the wall's order.
    let panels: [WallPanel]
    private let source: HoldLinkSource
    private(set) var leftPanel: WallPanel?
    private(set) var rightPanel: WallPanel?
    private(set) var leftHolds: [PanelHold] = []
    private(set) var rightHolds: [PanelHold] = []
    private(set) var leftPick: UUID?
    private(set) var rightPick: UUID?
    private(set) var links: [HoldLinkPair] = []
    private(set) var status: WallLinkStatus?
    /// The link shown on both photos (Show, or a linked hold tapped), with its number in the list.
    private(set) var preview: (pair: HoldLinkPair, number: Int)?
    private(set) var createdCount = 0
    private(set) var isLoaded = false
    private(set) var isBusy = false
    var failure: String?

    init(panels: [WallPanel], source: HoldLinkSource) {
        self.panels = panels.filter { $0.id != nil }
        self.source = source
    }

    var isFinalized: Bool {
        status?.isFinalized ?? false
    }

    var canLink: Bool {
        leftPick != nil && rightPick != nil && !isBusy
    }

    var doubles: Set<UUID> {
        PanelLinkOverview.doubles(left: leftHolds.map(\.id), right: rightHolds.map(\.id), links: links)
    }

    /// The links between the two shown panels, numbered from 1 in this order.
    var between: [HoldLinkPair] {
        PanelLinkOverview.between(left: leftHolds.map(\.id), right: rightHolds.map(\.id), links: links)
    }

    func holds(_ side: Side) -> [PanelHold] {
        side == .left ? leftHolds : rightHolds
    }

    func pick(_ side: Side) -> UUID? {
        side == .left ? leftPick : rightPick
    }

    func panel(_ side: Side) -> WallPanel? {
        side == .left ? leftPanel : rightPanel
    }

    func state(_ hold: UUID) -> PanelLinkOverview.State {
        PanelLinkOverview.state(hold, links: links, doubles: doubles)
    }

    func mark(_ hold: UUID, on side: Side) -> String? {
        let other = Set(holds(side == .left ? .right : .left).map(\.id))
        return PanelLinkOverview.mark(hold, other: other, links: links)
    }

    func load() async {
        guard let pair = PanelLinkOverview.initialPair(panels) else {
            isLoaded = true
            return
        }
        await run {
            take(try await source.links())
            leftPanel = pair.left
            rightPanel = pair.right
            try await loadHolds()
        }
        isLoaded = true
    }

    /// Shows another panel on one side; the other side's panel cannot be chosen twice.
    func choose(_ panel: WallPanel, on side: Side) async {
        guard panel.id != self.panel(side == .left ? .right : .left)?.id else {
            return
        }
        if side == .left {
            leftPanel = panel
        } else {
            rightPanel = panel
        }
        await run { try await loadHolds() }
    }

    /// A tap on a hold picks it on its side; a hold of a link between the shown panels also shows that link.
    func tap(_ hold: UUID, on side: Side) {
        if side == .left {
            leftPick = hold
        } else {
            rightPick = hold
        }
        failure = nil
        if let index = between.firstIndex(where: { $0.involves(hold) }) {
            preview = (between[index], index + 1)
        } else {
            preview = nil
        }
    }

    func clearSelection() {
        leftPick = nil
        rightPick = nil
        preview = nil
        failure = nil
    }

    func show(_ pair: HoldLinkPair) {
        preview = between.firstIndex(of: pair).map { (pair, $0 + 1) }
    }

    func link() async {
        guard let left = leftPick, let right = rightPick else {
            return
        }
        await run {
            take(try await source.link(left, right))
            createdCount += 1
            leftPick = nil
            rightPick = nil
            preview = nil
        }
    }

    func breakLink(_ pair: HoldLinkPair) async {
        await run {
            take(try await source.unlink(pair.a, pair.b))
            preview = nil
        }
    }

    /// "Finalize links" (true) or "Show the reminder again" (false).
    func setFinalized(_ finalized: Bool) async {
        await run { take(try await source.finalize(finalized)) }
    }

    private func loadHolds() async throws {
        guard let left = leftPanel?.id, let right = rightPanel?.id else {
            return
        }
        async let leftRead = source.holds(left)
        async let rightRead = source.holds(right)
        (leftHolds, rightHolds) = try await (leftRead, rightRead)
        clearSelection()
    }

    private func take(_ answer: HoldLinksResponse) {
        links = HoldLinkPair.from(answer.pairs ?? [])
        status = answer.status ?? status
    }

    private func run(_ work: () async throws -> Void) async {
        isBusy = true
        defer { isBusy = false }
        do {
            try await work()
            failure = nil
        } catch is CancellationError {
            return
        } catch {
            failure = PanelLinkText.message(for: error)
        }
    }
}
