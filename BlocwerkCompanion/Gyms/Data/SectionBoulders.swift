import Foundation

/// A section with the boulders there now, or those that stood there before.
struct SectionBoulders: Codable, Equatable, Sendable {
    let id: UUID
    let name: String
    let isClosed: Bool
    let hasArchive: Bool
    /// The latest set first, those without a day last.
    let boulders: [SectionBoulder]
    /// The reader may add boulders there now. These are nil from an instance that takes no changes from the app.
    var mayAdd: Bool? = nil
    /// The reader runs the gym.
    var mayManage: Bool? = nil
    /// For whoever runs the gym: the reset they can undo.
    var lastReset: SectionLastReset? = nil
    /// The levels a form offers; nil while the gym's own grades are off.
    var levels: [GradeLevel]? = nil
    /// Only in a visitor's read; who is signed in has it from the setting plan.
    var nextReset: CalendarDay? = nil
}
