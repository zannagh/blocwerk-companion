import Foundation

/// A boulder of a gym's section, as its label at the wall says it.
struct SectionBoulder: Codable, Hashable, Identifiable, Sendable {
    let id: UUID
    let name: String
    /// A Font grade; nil when the gym gave none.
    let grade: String?
    /// See `SectionColor`.
    let holdColor: String?
    let setOn: CalendarDay?
    /// What else has to be known before climbing it.
    let rule: String?
    /// Answered only to the gym's people and to whoever added it.
    let isTakenDown: Bool
    /// The reader's own best result there.
    let myBest: AscentType?
    /// Its place on the gym's map; only a visitor's read says it here, the account's comes with the map.
    var place: GymMapPoint? = nil
    /// Nil from an instance without styles.
    var tags: SectionTags? = nil
    /// Its level in a gym with its own grades; see `BoulderLevel`.
    var level: BoulderLevel? = nil
}
