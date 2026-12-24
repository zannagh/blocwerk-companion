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

    /// The bright holds and their kinds; nil without a highlight.
    var lit: [UUID: PanelHoldChange.Kind]? {
        guard isHighlighting else {
            return nil
        }
        return Dictionary(highlight.lit(model.holds).compactMap { hold in hold.change?.kind.map { (hold.id, $0) } }) { first, _ in first }
    }

    /// The holds on the photo. One the last update did not find may not be there any more: it shows only under a highlight
    /// that names it, while it is picked, and with an edit that is not saved yet.
    var shownHolds: [EditedHold] {
        let lit = lit
        return model.holds.filter { hold in
            hold.change?.kind != .notFound || lit?[hold.id] != nil || hold.id == model.selectedId
                || model.original[hold.id] != hold || model.marked.contains(hold.id)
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
        if tool != .select {
            choose(.select)
        }
        showsMore = false
        model.selectedId = id
    }
}
