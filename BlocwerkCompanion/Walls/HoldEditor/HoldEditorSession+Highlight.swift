import Foundation

/// The highlight "Changes" of the open panel.
extension HoldEditorSession {
    /// A merge or split shows its own lines: the highlight waits until it is done.
    var isHighlighting: Bool {
        highlight.isOn && !isToolBusy
    }

    /// The holds of each kind on the photo; a kind without holds is not in it.
    var changeCounts: [PanelHoldChange.Kind: Int] {
        Dictionary(model.holds.compactMap { $0.change?.kind }.map { ($0, 1) }, uniquingKeysWith: +)
    }

    /// The bright holds and their kinds; nil without a highlight, and when nothing is left to highlight: the photo is then
    /// not darkened.
    var lit: [UUID: PanelHoldChange.Kind]? {
        let bright = isHighlighting ? highlight.lit(model.holds) : []
        return bright.isEmpty ? nil : Dictionary(bright.compactMap { hold in hold.change?.kind.map { (hold.id, $0) } }) { first, _ in first }
    }

    /// Holds that are added or changed here and not saved yet.
    var unsaved: Set<UUID> {
        Set(model.holds.filter { model.original[$0.id] != $0 }.map(\.id)).union(model.marked)
    }

    /// The holds on the photo. One the last update did not find may not be there any more: it shows only under a highlight
    /// that names it, while it is picked, and with an edit that is not saved yet.
    var shownHolds: [EditedHold] {
        let lit = lit
        let unsaved = unsaved
        return model.holds.filter { hold in
            hold.change?.kind != .notFound || lit?[hold.id] != nil || hold.id == model.selectedId || unsaved.contains(hold.id)
        }
    }

    /// The two lines between "previous" and "next".
    var walkLines: (first: String, second: String) {
        let bright = highlight.lit(model.holds)
        guard let index = bright.firstIndex(where: { $0.id == highlight.current }) else {
            let only = highlight.only.flatMap { changeCounts[$0] == nil ? nil : $0 }
            return HoldEditorText.beforeWalk(bright.count, only: only)
        }
        return ("\(index + 1) of \(bright.count)", bright[index].change?.text ?? "")
    }

    /// The next bright hold (1) or the one before (-1) is picked, so its card offers what can be done about it.
    func walk(_ way: Int) {
        guard let id = highlight.step(way, in: model.holds) else {
            return
        }
        // Also with Select already on: it ends a drag another finger still holds, or that would move the next hold.
        choose(.select)
        model.selectedId = id
    }
}
