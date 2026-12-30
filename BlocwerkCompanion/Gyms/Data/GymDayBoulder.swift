import Foundation

/// A boulder that hung on a day, and what the reader logged on it that day.
struct GymDayBoulder: Codable, Equatable, Identifiable, Sendable {
    let id: UUID
    let name: String
    let grade: String?
    let holdColor: String?
    let setOn: CalendarDay?
    let place: GymMapPoint?
    /// Taken down since.
    let isGone: Bool
    var loggedThatDay: AscentType? = nil
    /// Its level in a gym with its own grades; see `BoulderLevel`.
    var level: BoulderLevel? = nil

    /// It as the map's picture takes a boulder, with `best` for its check marks.
    func onMap(best: AscentType?) -> SectionBoulder {
        SectionBoulder(
            id: id, name: name, grade: grade, holdColor: holdColor, setOn: setOn, rule: nil, isTakenDown: isGone,
            myBest: best, place: place, level: level)
    }
}

extension GymDayBoulder {
    /// A logged result that is left out or not known is none.
    init(from decoder: any Decoder) throws {
        let from = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            id: try from.decode(UUID.self, forKey: .id), name: try from.decode(String.self, forKey: .name),
            grade: try from.decodeIfPresent(String.self, forKey: .grade),
            holdColor: try from.decodeIfPresent(String.self, forKey: .holdColor),
            setOn: try from.decodeIfPresent(CalendarDay.self, forKey: .setOn),
            place: try from.decodeIfPresent(GymMapPoint.self, forKey: .place),
            isGone: try from.decodeIfPresent(Bool.self, forKey: .isGone) ?? false,
            loggedThatDay: try? from.decode(AscentType.self, forKey: .loggedThatDay),
            level: try from.decodeIfPresent(BoulderLevel.self, forKey: .level))
    }
}
