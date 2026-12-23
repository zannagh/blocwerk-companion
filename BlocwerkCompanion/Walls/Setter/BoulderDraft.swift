import Foundation

/// A boulder as the setter form makes it: what a create or a revise sends. The id is the boulder's own (minted on
/// the iPhone for a create, so a replay of the same create is the same boulder).
struct BoulderDraft: Codable, Hashable, Sendable {
    var id: UUID
    var name: String
    var grade: String?
    /// A circuit's grades of two and more laps. Nil leaves them to the server (as in a queue stored before circuits); a
    /// revise sends an empty list to remove them.
    var lapGrades: [String]? = nil
    var isDraft: Bool
    var kickboardFootholdsOn = true
    var handsFollowFeet = true
    var footColorOnly: String?
    var noMatch = false
    var customRule: String?
    /// The `BoulderStyle` flags.
    var styles = 0
    /// Every style flag the form could switch off (a revise only): the server keeps the boulder's other styles.
    var knownStyles: Int? = nil
    /// The hold types by key: built-in names, `custom-<bit>` for the wall's own (a revise only; empty clears them, nil
    /// leaves them to the server).
    var holdTypes: [String]? = nil
    /// Every hold-type flag the form could switch off (a revise only): the server keeps the boulder's other types.
    var knownHoldTypes: Int? = nil
    var holds: [DraftHold]
    /// The boulder this one is a variant of (a create only).
    var variantOf: UUID?
    /// The setters by user id; nil leaves them to the server (a create credits the caller, a revise keeps them).
    var setters: [UUID]? = nil
    /// The setter confirmed guessed holds: a revise sends the holds even if they look unchanged (it signs off the
    /// review, as the web's save does).
    var confirmsHolds: Bool? = nil
}
