import Foundation

/// What the wall's panels and the reader's answers say together: the places to choose from, the next panel and what
/// is still in the way of sending.
struct PanelPhotoPlan: Hashable, Sendable {
    let places: [PanelPlace]
    let draft: PanelPhotoDraft

    init(wall: WallDocument, draft: PanelPhotoDraft) {
        self.draft = draft
        var live = wall.panels.map { PanelPlace(cell: PanelCell(col: $0.col, row: $0.row), sha: $0.sha, isLive: true) }
        if live.isEmpty, let sha = wall.photoSha {
            live = [PanelPlace(cell: .centre, sha: sha, isLive: true)]
        }
        let taken = Set(live.map(\.cell))
        let reached = taken.union(draft.answers.map(\.cell))
        let empty: Set<PanelCell> = reached.isEmpty
            ? [.centre]
            : reached.reduce(into: Set(draft.answers.map(\.cell))) { $0.formUnion($1.neighbours) }.subtracting(taken)
        // A new panel also needs the place closer to the centre, as the server asks.
        let open = empty.filter { cell in cell.towardCentre.map(reached.contains) ?? true }
        places = (live + open.map { PanelPlace(cell: $0, sha: nil, isLive: false) }).sorted { $0.cell < $1.cell }
    }

    var livePlaces: [PanelPlace] { places.filter(\.isLive) }
    var emptyPlaces: [PanelPlace] { places.filter { !$0.isLive } }

    /// Panels to show in the list: the wall's own and the new ones with a photo.
    var listed: [PanelPlace] {
        places.filter { $0.isLive || draft.answer(for: $0.cell) != nil }
    }

    /// Panels still without a photo or a "keep", in the order to photograph them; on a wall without panels its first
    /// empty place.
    var open: [PanelCell] {
        let live = livePlaces.map(\.cell)
        let wanted = live.isEmpty ? emptyPlaces.map(\.cell) : live
        return wanted.filter { draft.answer(for: $0) == nil && !draft.kept.contains($0) }
    }

    func place(_ cell: PanelCell) -> PanelPlace? {
        places.first { $0.cell == cell }
    }

    func isOutdated(_ cell: PanelCell) -> Bool {
        draft.answer(for: cell)?.isOutdated(on: places) ?? false
    }

    /// Why the photos cannot be sent yet, in the reader's words; empty when they can.
    var blockers: [String] {
        var found: [String] = []
        if draft.answers.isEmpty {
            found.append("Add a photo of at least one panel.")
        }
        if !draft.waiting.isEmpty {
            found.append("Say which panel each photo is for.")
        }
        found += draft.answers.map(\.cell).sorted().compactMap(blocker)
        return found
    }

    /// The wall's panels without a new photo, which would keep their old holds.
    var keepingPhoto: [PanelCell] {
        livePlaces.map(\.cell).filter { draft.answer(for: $0) == nil }
    }

    /// Why the wall cannot be started over with these photos; nil when it can.
    var startOverBlocker: String? {
        keepingPhoto.isEmpty ? nil : "Starting over needs a new photo of every panel. Still without one: "
            + keepingPhoto.map(\.name).joined(separator: ", ") + "."
    }

    private func blocker(_ cell: PanelCell) -> String? {
        if isOutdated(cell) {
            return "\(cell.name): the wall changed since you answered. Check this panel again."
        }
        if place(cell)?.isLive != true {
            return livePlaces.isEmpty
                ? "This wall has no photo yet. Add its first photo in Wall Settings, or share the files."
                : "\(cell.name) is new. New panels cannot be sent from the app yet. Share the files instead."
        }
        guard let inner = cell.towardCentre, draft.answer(for: inner) == nil else {
            return nil
        }
        return "\(cell.name) also needs a new photo of the \(inner.nameInSentence)."
    }
}
