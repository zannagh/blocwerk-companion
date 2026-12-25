import Foundation

/// The unsaved edits of a panel at one moment, as undo and redo put them back.
struct HoldEditorSnapshot: Equatable, Sendable {
    let holds: [EditedHold]
    let deleted: [UUID]
    let marked: [UUID]
    var unmarked: [UUID] = []
}
