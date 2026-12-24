import Foundation

/// The highlights of the open panel.
extension HoldEditorSession {
    /// What can be highlighted, in the order of the Layers sheet.
    var highlights: [EditorHighlight] {
        [.changes(model.holds)]
    }

    /// The highlight that is on.
    var highlighted: EditorHighlight? {
        highlights.first { $0.key == highlight.key }
    }

    /// The bright holds in the order of the walk.
    var walkHolds: [EditedHold] {
        highlight.lit(model.holds, by: highlighted)
    }

    /// A merge or split shows its own lines: the highlight waits until it is done.
    var isHighlighting: Bool {
        highlight.isOn && !isToolBusy
    }

    /// The bright holds and their looks; nil without a highlight, and when nothing is left to highlight: the photo is then
    /// not darkened.
    var lit: [UUID: HighlightLook]? {
        guard isHighlighting, let highlighted else {
            return nil
        }
        let looks = highlight.chips(of: highlighted).flatMap { chip in chip.lines.keys.map { ($0, chip.look) } }
        return looks.isEmpty ? nil : Dictionary(looks) { first, _ in first }
    }

    /// Nil ends the highlight. The one that is on already goes on where its walk is.
    func show(_ key: HighlightKey?) {
        guard let key else {
            highlight.stop()
            return
        }
        if highlight.key != key {
            highlight.start(key)
        }
    }

    /// Holds that are added or changed here and not saved yet.
    var unsaved: Set<UUID> {
        Set(model.holds.filter { model.original[$0.id] != $0 }.map(\.id)).union(model.marked)
    }

    /// How many holds the last update did not find.
    var notFoundCount: Int {
        model.holds.count { $0.change?.kind == .notFound }
    }

    /// The holds on the photo. One the last update did not find may not be there any more: it shows only when asked for,
    /// under a highlight that names it, while it is picked, and with an edit that is not saved yet.
    var shownHolds: [EditedHold] {
        guard !layers.notFound else {
            return model.holds
        }
        let lit = lit
        let unsaved = unsaved
        return model.holds.filter { hold in
            hold.change?.kind != .notFound || lit?[hold.id] != nil || hold.id == model.selectedId || unsaved.contains(hold.id)
        }
    }

    /// The two lines between "previous" and "next".
    var walkLines: (first: String, second: String) {
        let bright = walkHolds
        guard let index = bright.firstIndex(where: { $0.id == highlight.current }) else {
            let word = highlighted.map { highlight.alone(in: $0)?.word ?? $0.word } ?? ""
            return HoldEditorText.beforeWalk(bright.count, word: word)
        }
        let id = bright[index].id
        let line = highlighted?.chips.lazy.compactMap { $0.lines[id] }.first ?? ""
        return ("\(index + 1) of \(bright.count)", line)
    }

    /// The next bright hold (1) or the one before (-1) is picked, so its card offers what can be done about it.
    func walk(_ way: Int) {
        guard let id = highlight.step(way, in: walkHolds) else {
            return
        }
        // Also with Select already on: it ends a drag another finger still holds, or that would move the next hold.
        choose(.select)
        model.selectedId = id
    }
}
