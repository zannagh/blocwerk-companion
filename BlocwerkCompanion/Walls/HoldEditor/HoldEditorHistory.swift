import Foundation

/// The editor's undo and redo: one snapshot per finished step. A drag or a slider pull is one step, open from `begin`
/// to `end`.
struct HoldEditorHistory: Sendable {
    private var past: [HoldEditorSnapshot] = []
    private var future: [HoldEditorSnapshot] = []
    private var start: HoldEditorSnapshot?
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

    mutating func begin(_ current: HoldEditorSnapshot) {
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
        return back
    }

    mutating func redo(from current: HoldEditorSnapshot) -> HoldEditorSnapshot? {
        typing = nil
        guard let next = future.popLast() else {
            return nil
        }
        past.append(current)
        return next
    }
}
