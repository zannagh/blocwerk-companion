import Foundation

/// The highlights of the open panel.
extension HoldEditorSession {
    /// What can be highlighted, in the order of the Layers sheet.
    var highlights: [EditorHighlight] {
        model.offers.highlights.map(build)
    }

    /// The highlight that is on. Only this one is built: it is asked for on every frame of a drag.
    var highlighted: EditorHighlight? {
        highlight.key.map(build)
    }

    private func build(_ key: HighlightKey) -> EditorHighlight {
        switch key {
        case .changes: .changes(model.holds)
        case .usage: .usage(countedHolds, uses: model.uses, isUnread: model.isUsesUnread)
        case .missing: .missing(countedHolds)
        case .suggested: .suggested(countedHolds)
        case .unchecked: .unchecked(countedHolds, ids: labels?.unchecked ?? [])
        }
    }

    /// A hold the last update did not find counts for "Usage", "Missing details", "Suggested colours" and the heat map
    /// only while such holds are shown.
    var countedHolds: [EditedHold] {
        model.holds.filter { layers.notFound || $0.change?.kind != .notFound }
    }

    /// The bright holds in the order of the walk.
    var walkHolds: [EditedHold] {
        highlight.lit(model.holds, by: highlighted)
    }

    /// A merge or split shows its own lines: the highlight waits until it is done.
    var isHighlighting: Bool {
        highlight.isOn && !isAnsweringTool
    }

    /// The holds a highlight draws and their looks, the faint ones too; nil without a highlight, and when nothing is left to
    /// highlight: the photo is then not darkened.
    var lit: [UUID: HighlightLook]? {
        guard isHighlighting, let highlighted else {
            return nil
        }
        let faint = highlight.quiet(of: highlighted).flatMap { chip in
            var look = chip.look
            look.isFaint = true
            return chip.lines.keys.map { ($0, look) }
        }
        let bright = highlight.chips(of: highlighted).flatMap { chip in chip.lines.keys.map { ($0, chip.look) } }
        let looks = faint + bright
        return looks.isEmpty ? nil : Dictionary(looks) { first, _ in first }
    }

    /// The numbers on the bright holds.
    var numbers: [UUID: Int] {
        guard isHighlighting, let highlighted else {
            return [:]
        }
        return highlight.chips(of: highlighted).reduce(into: [:]) { all, chip in all.merge(chip.numbers) { first, _ in first } }
    }

    /// Nil ends the highlight. The one that is on already goes on where its walk is.
    func show(_ key: HighlightKey?) {
        guard let key else {
            highlight.stop()
            return
        }
        if highlight.key != key {
            highlight.start(key)
            if key == .unchecked {
                let order = (labels?.unchecked ?? []).enumerated().map { ($0.element, $0.offset) }
                highlight.ranks = Dictionary(order) { first, _ in first }
            }
            usageRequests += key == .usage ? 1 : 0
        }
    }

    /// Holds that are added or changed here and not saved yet.
    var unsaved: Set<UUID> {
        Set(model.holds.filter { model.original[$0.id] != $0 }.map(\.id)).union(model.marked).union(model.unmarked)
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
        let highlighted = highlighted
        if let highlighted, let pending = highlighted.pending {
            return (highlighted.name, pending)
        }
        let bright = highlight.lit(model.holds, by: highlighted)
        guard let index = bright.firstIndex(where: { $0.id == highlight.current }) else {
            if let answered = highlighted?.answered, answeredHolds.contains(where: { $0.id == highlight.current }),
               !bright.isEmpty || highlight.wentBack {
                return ("Answered", answered)
            }
            let word = highlighted.map { highlight.alone(in: $0)?.word ?? $0.word } ?? ""
            return HoldEditorText.beforeWalk(bright.count, word: word)
        }
        let id = bright[index].id
        let line = highlighted?.chips.lazy.compactMap { $0.lines[id] }.first ?? ""
        return ("\(index + 1) of \(bright.count)", line)
    }

    /// The next bright hold (1) or the one before (-1) is picked, so its card offers what can be done about it; under
    /// "Name" its name can be typed, and that tool stays.
    func walk(_ way: Int) {
        guard let id = highlight.step(way, in: walkHolds, answered: answeredHolds) else {
            return
        }
        // Also with Select already on: it ends a drag another finger still holds, or that would move the next hold.
        choose(tool == .name ? .name : .select)
        model.selectedId = id
        arrival = nil
    }
}
