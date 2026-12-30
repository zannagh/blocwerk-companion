import Foundation

/// A boulder standing in an open section, as the map knows it.
struct GymMapBoulder: Codable, Equatable, Identifiable, Sendable {
    let id: UUID
    let sectionId: UUID
    let name: String
    let grade: String?
    let holdColor: String?
    let setOn: CalendarDay?
    /// Nil without a dot; it can lie outside its section as that is drawn now.
    let place: GymMapPoint?
    /// The reader's best log; nil without one or signed out.
    var myBest: AscentType? = nil
    /// Nil from an instance without styles.
    var tags: SectionTags? = nil
    /// Its level in a gym with its own grades; see `BoulderLevel`.
    var level: BoulderLevel? = nil
}

extension GymMapBoulder {
    /// A best log that is left out or not known is none.
    init(from decoder: any Decoder) throws {
        let from = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            id: try from.decode(UUID.self, forKey: .id), sectionId: try from.decode(UUID.self, forKey: .sectionId),
            name: try from.decode(String.self, forKey: .name), grade: try from.decodeIfPresent(String.self, forKey: .grade),
            holdColor: try from.decodeIfPresent(String.self, forKey: .holdColor),
            setOn: try from.decodeIfPresent(CalendarDay.self, forKey: .setOn),
            place: try from.decodeIfPresent(GymMapPoint.self, forKey: .place),
            myBest: try? from.decode(AscentType.self, forKey: .myBest),
            tags: try from.decodeIfPresent(SectionTags.self, forKey: .tags),
            level: try from.decodeIfPresent(BoulderLevel.self, forKey: .level))
    }
}
