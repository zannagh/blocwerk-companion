import Foundation

/// The editor's undo and redo: one snapshot per finished step. A drag or a slider pull is one step, open from `begin`
/// to `end`.
struct HoldEditorHistory: Sendable {
    private var past: [HoldEditorSnapshot] = []
    private var future: [HoldEditorSnapshot] = []
    private var start: HoldEditorSnapshot?
    /// Counted up with every step that is begun, undone or redone; one that is taken back counts too, and so does an
    /// end of the history: a number never comes twice.
    private(set) var steps = 0
    /// The hold whose name is being typed: its last step takes in the next letters too, until anything else happens.
    var typing: UUID?

    var isOpen: Bool {
        start != nil
    }

    var canUndo: Bool {
        !past.isEmpty
    }

    var canRedo: Bool {
        !future.isEmpty
    }

    /// Nothing can be undone from here on, as after a save.
    mutating func clear() {
        let next = steps + 1
        self = HoldEditorHistory()
        steps = next
    }

    mutating func begin(_ current: HoldEditorSnapshot) {
        steps += start == nil ? 1 : 0
        start = start ?? current
        typing = nil
    }

    /// A step that changed nothing leaves no trace.
    mutating func end(_ current: HoldEditorSnapshot) {
        if let start, start != current {
            past.append(start)
            future = []
        }
        start = nil
    }

    /// Ends the open step without keeping it: the state to go back to.
    mutating func cancel() -> HoldEditorSnapshot? {
        defer { start = nil }
        return start
    }

    mutating func undo(from current: HoldEditorSnapshot) -> HoldEditorSnapshot? {
        typing = nil
        guard let back = past.popLast() else {
            return nil
        }
        future.append(current)
        steps += 1
        return back
    }

    mutating func redo(from current: HoldEditorSnapshot) -> HoldEditorSnapshot? {
        typing = nil
        guard let next = future.popLast() else {
            return nil
        }
        past.append(current)
        steps += 1
        return next
    }
}
