import Foundation

/// The walk through the highlight that is on: which one, which chip alone, and where it is. The rules are the web editor's.
struct HoldHighlight: Equatable, Sendable {
    /// The walk goes along rows of this height (a share of the photo's), there and back.
    private static let row = 0.11

    /// The highlight that is on; nil without one.
    private(set) var key: HighlightKey?
    /// The key of the one chip asked for, or nil for all.
    private(set) var only: String?
    /// The hold the walk is at.
    private(set) var current: UUID?
    /// Its place in the walk. Kept when the hold is settled, so that the walk goes on from there.
    private var place: Int?

    var isOn: Bool {
        key != nil
    }

    /// The same highlight on another photo: the walk starts anew.
    var onAnotherPhoto: HoldHighlight {
        var next = self
        next.current = nil
        next.place = nil
        return next
    }

    mutating func start(_ key: HighlightKey) {
        self = HoldHighlight()
        self.key = key
    }

    mutating func stop() {
        self = HoldHighlight()
    }

    /// Only this chip, or all again.
    mutating func choose(_ chip: String, of key: HighlightKey) {
        let next = only == chip ? nil : chip
        start(key)
        only = next
    }

    /// The one chip asked for. Once its last hold is settled it gives way to all.
    func alone(in highlight: EditorHighlight) -> HighlightChip? {
        highlight.chips.first { $0.key == only && $0.count > 0 }
    }

    /// The chips whose holds are bright.
    func chips(of highlight: EditorHighlight) -> [HighlightChip] {
        alone(in: highlight).map { [$0] } ?? highlight.chips.filter { !$0.startsOff }
    }

    /// The chips that are off: their holds stay dark, with a faint line.
    func quiet(of highlight: EditorHighlight) -> [HighlightChip] {
        alone(in: highlight) == nil ? highlight.chips.filter(\.startsOff) : []
    }

    /// The bright holds in the order of the walk.
    func lit(_ holds: [EditedHold], by highlight: EditorHighlight?) -> [EditedHold] {
        let ids = Set(highlight.map { chips(of: $0).flatMap(\.lines.keys) } ?? [])
        return holds.filter { ids.contains($0.id) }.sorted(by: Self.comesBefore)
    }

    /// The next hold of the walk (1) or the one before (-1); nil when nothing is bright.
    mutating func step(_ way: Int, in walk: [EditedHold]) -> UUID? {
        guard !walk.isEmpty else {
            return nil
        }
        let next = if let index = walk.firstIndex(where: { $0.id == current }) {
            index + way
        } else if let place {
            // The hold was settled and is gone from the walk: the one after it has its place now.
            way > 0 ? place : place - 1
        } else {
            way > 0 ? 0 : -1
        }
        let index = (next % walk.count + walk.count) % walk.count
        place = index
        current = walk[index].id
        return current
    }

    /// The reader picked a bright hold: the walk goes on from there.
    mutating func arrive(at id: UUID, in walk: [EditedHold]) {
        if let index = walk.firstIndex(where: { $0.id == id }) {
            place = index
            current = id
        }
    }

    private static func comesBefore(_ a: EditedHold, _ b: EditedHold) -> Bool {
        let rowA = Int(a.y / row)
        let rowB = Int(b.y / row)
        guard rowA == rowB else {
            return rowA < rowB
        }
        return rowA.isMultiple(of: 2) ? a.x < b.x : a.x > b.x
    }
}
