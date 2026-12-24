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
}
