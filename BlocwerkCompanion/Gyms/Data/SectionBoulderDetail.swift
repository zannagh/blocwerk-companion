import Foundation

/// One boulder of a gym's section with the reader's own logs and stars, as `GET /api/v1/gyms/{g}/boulders/{b}` sends it.
struct SectionBoulderDetail: Codable, Equatable, Sendable {
    let id: UUID
    let gymId: UUID
    let gymName: String
    let sectionId: UUID
    let sectionName: String
    let isSectionClosed: Bool
    let name: String
    /// A Font grade; nil when the gym gave none.
    let grade: String?
    let holdColor: String?
    let setOn: CalendarDay?
    let rule: String?
    /// Gone from the wall; it is still logged.
    let isArchived: Bool
    let isTakenDown: Bool
    /// Only somebody who shares their name in gyms.
    let addedBy: String?
    let addedByMe: Bool
    /// Log, rate, comment and add a video.
    let mayTakePart: Bool
    /// Delete anybody's comments and videos here.
    let mayModerate: Bool
    /// How others see the reader.
    let shownAs: SectionNaming
    let rating: SectionBoulderRating
    /// The reader's own, newest first.
    let logs: [SectionBoulderLog]
    /// What the reader may do to the boulder itself; all nil from an instance that takes no changes from the app.
    var mayEdit: Bool? = nil
    /// Their changes may set the grade.
    var mayGrade: Bool? = nil
    var mayArchive: Bool? = nil
    var mayBringBack: Bool? = nil
    /// For the people who run the gym: how many are gone because of the climber who marked this one as gone, this one
    /// included; else 0.
    var goneBySamePerson: Int? = nil
    /// Nil from an instance without styles.
    var tags: SectionTags? = nil
    /// The reader's vote on them.
    var myStyles: SectionStyleChoice? = nil
    var maySayStyles: Bool? = nil
    /// What climbers named and the gym does not show, for the people who run it; nil for anybody else and from an instance
    /// without the route.
    var hiddenStyles: SectionStyleChoice? = nil
    /// Its level in a gym with its own grades; see `BoulderLevel`.
    var level: BoulderLevel? = nil
    /// As a section's; a retired level the boulder still has is among them.
    var levels: [GradeLevel]? = nil
    /// Its place on the gym's map; nil without one and from an instance that has none for boulders.
    var place: GymMapPoint? = nil
    /// Only in a visitor's read, as a section's.
    var nextReset: CalendarDay? = nil
}
