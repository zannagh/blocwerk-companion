import Foundation
import Observation

/// The "link holds across panels" tool, as on the web: two live panels side by side, a hold picked on each, then
/// "Link hold"; the links between the two shown panels can be shown and broken, and the reminder finalized or shown
/// again. Every write answers the wall's links; the tool keeps the links it knows in their order and adds new ones at
/// the end, so "Link N" keeps its number while the instance sorts its answer by hold id.
@MainActor
@Observable
final class PanelLinkModel {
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

    func holds(_ side: PanelLinkSide) -> [PanelHold] {
        side == .left ? leftHolds : rightHolds
    }

    func pick(_ side: PanelLinkSide) -> UUID? {
        side == .left ? leftPick : rightPick
    }

    func panel(_ side: PanelLinkSide) -> WallPanel? {
        side == .left ? leftPanel : rightPanel
    }

    func state(_ hold: UUID) -> PanelLinkState {
        PanelLinkOverview.state(hold, links: links, doubles: doubles)
    }

    func mark(_ hold: UUID, on side: PanelLinkSide) -> String? {
        PanelLinkOverview.mark(hold, other: Set(holds(side.other).map(\.id)), links: links)
    }

    /// Reads the links and the first pair's holds; the panels show only once both photos' holds are read.
    func load() async {
        guard let pair = PanelLinkOverview.initialPair(panels), let left = pair.left.id, let right = pair.right.id else {
            isLoaded = true
            return
        }
        await run {
            take(try await source.links())
            async let leftRead = source.holds(left)
            async let rightRead = source.holds(right)
            let (leftHolds, rightHolds) = try await (leftRead, rightRead)
            show(pair.left, leftHolds, on: .left)
            show(pair.right, rightHolds, on: .right)
        }
        isLoaded = true
    }

    /// Shows another panel on one side, once its holds are read; a failed read keeps the panel shown before. The other
    /// side's panel cannot be chosen twice.
    func choose(_ panel: WallPanel, on side: PanelLinkSide) async {
        guard let id = panel.id, id != self.panel(side.other)?.id, id != self.panel(side)?.id else {
            return
        }
        await run {
            let holds = try await source.holds(id)
            show(panel, holds, on: side)
        }
    }

    /// A tap on a hold picks it on its side; a hold of a link between the shown panels also shows that link.
    func tap(_ hold: UUID, on side: PanelLinkSide) {
        if side == .left {
            leftPick = hold
        } else {
            rightPick = hold
        }
        failure = nil
        preview = between.firstIndex { $0.involves(hold) }.map { (between[$0], $0 + 1) }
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
        guard let left = leftPick, let right = rightPick, !isBusy else {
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
        guard !isBusy else {
            return
        }
        await run {
            take(try await source.unlink(pair.a, pair.b))
            preview = nil
        }
    }

    /// "Finalize links" (true) or "Show the reminder again" (false).
    func setFinalized(_ finalized: Bool) async {
        await run { take(try await source.finalize(finalized)) }
    }

    /// The panel and its holds together, so a photo never shows another panel's outlines.
    private func show(_ panel: WallPanel, _ holds: [PanelHold], on side: PanelLinkSide) {
        if side == .left {
            leftPanel = panel
            leftHolds = holds
        } else {
            rightPanel = panel
            rightHolds = holds
        }
        clearSelection()
    }

    /// The links as the instance has them, in the order the tool knew them, new ones at the end.
    private func take(_ answer: HoldLinksResponse) {
        links = Self.merged(known: links, fresh: HoldLinkPair.from(answer.pairs ?? []))
        status = answer.status ?? status
    }

    static func merged(known: [HoldLinkPair], fresh: [HoldLinkPair]) -> [HoldLinkPair] {
        let kept = known.filter { old in fresh.contains { $0.joins(old.a, old.b) } }
        return kept + fresh.filter { new in !kept.contains { $0.joins(new.a, new.b) } }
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
