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
    /// The holds of this walk that were answered, the last one at the end: the way back still leads to them.
    private(set) var answered: [UUID] = []
    /// The walk's own order, where the instance names one; rows otherwise.
    var ranks: [UUID: Int] = [:]
    /// The last step was one back.
    private(set) var wentBack = false

    var isOn: Bool {
        key != nil
    }

    /// The same highlight on another photo: the walk starts anew.
    var onAnotherPhoto: HoldHighlight {
        var next = self
        next.current = nil
        next.place = nil
        next.answered = []
        next.wentBack = false
        return next
    }

    mutating func start(_ key: HighlightKey) {
        self = HoldHighlight()
        self.key = key
    }

    mutating func stop() {
        self = HoldHighlight()
    }

    /// A hold of this walk was answered here, or the answer taken back.
    mutating func note(_ id: UUID, isAnswered: Bool) {
        answered.removeAll { $0 == id }
        if isAnswered {
            answered.append(id)
            wentBack = false
        }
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
        return holds.filter { ids.contains($0.id) }.sorted(by: comesBefore)
    }

    /// The next hold of the walk (1) or the one before (-1); nil when there is none to go to. The way back leads to the
    /// answered ones too.
    mutating func step(_ way: Int, in walk: [EditedHold], answered past: [EditedHold] = []) -> UUID? {
        let lit = Set(walk.map(\.id))
        let places = past.isEmpty ? walk : (walk + past.filter { !lit.contains($0.id) }).sorted(by: comesBefore)
        let target: EditedHold
        if let index = places.firstIndex(where: { $0.id == current }) {
            let ahead = (1...places.count).lazy.map { places[Self.wrapped(index + way * $0, places.count)] }
            guard let next = ahead.first(where: { way < 0 || lit.contains($0.id) }) else {
                return nil
            }
            target = next
        } else {
            guard !walk.isEmpty else {
                return way < 0 ? stepBack(to: past) : nil
            }
            // The hold was settled and is gone from the walk: the one after it has its place now.
            let next = if let place { way > 0 ? place : place - 1 } else { way > 0 ? 0 : -1 }
            target = walk[Self.wrapped(next, walk.count)]
        }
        place = walk.firstIndex { $0.id == target.id } ?? walk.count { comesBefore($0, target) }
        current = target.id
        wentBack = way < 0
        return current
    }

    /// Nothing is bright any more and the walk's hold was removed: back to the last answered one that is still there.
    private mutating func stepBack(to past: [EditedHold]) -> UUID? {
        guard let last = answered.last(where: { id in past.contains { $0.id == id } }) else {
            return nil
        }
        place = 0
        current = last
        wentBack = true
        return last
    }

    /// Takes in what became of the proposed colours, among all the panel's holds; true when the walk's hold has just been
    /// answered: kept, given another colour, or removed. Each answer is told once; a hold that is open again can be answered anew.
    mutating func settle(_ holds: [EditedHold], walk: [EditedHold]) -> Bool {
        guard key == .suggested else {
            return false
        }
        let open = Set(holds.filter(\.colorStillProposed).map(\.id))
        answered.removeAll(where: open.contains)
        guard let current else {
            return false
        }
        // Holds before it may have opened again: its place is taken anew. A removed one keeps the last.
        if let hold = holds.first(where: { $0.id == current }) {
            place = walk.firstIndex { $0.id == current } ?? walk.count { comesBefore($0, hold) }
        }
        guard !open.contains(current), !answered.contains(current) else {
            return false
        }
        answered.append(current)
        wentBack = false
        return true
    }

    /// The reader picked a bright hold: the walk goes on from there.
    mutating func arrive(at id: UUID, in walk: [EditedHold]) {
        if let index = walk.firstIndex(where: { $0.id == id }) {
            place = index
            current = id
        }
    }

    private static func wrapped(_ index: Int, _ count: Int) -> Int {
        (index % count + count) % count
    }

    private func comesBefore(_ a: EditedHold, _ b: EditedHold) -> Bool {
        if let first = ranks[a.id], let second = ranks[b.id] {
            return first < second
        }
        let rowA = Int(a.y / Self.row)
        let rowB = Int(b.y / Self.row)
        guard rowA == rowB else {
            return rowA < rowB
        }
        return rowA.isMultiple(of: 2) ? a.x < b.x : a.x > b.x
    }
}
