import Foundation

/// The boulders of a section that were set on one day; nil for those without one.
struct SectionSet: Equatable, Identifiable, Sendable {
    let day: CalendarDay?
    var boulders: [SectionBoulder]

    var id: String { day?.text ?? "" }

    /// One for each day, in the order of the list.
    static func sets(of boulders: [SectionBoulder]) -> [SectionSet] {
        var sets: [SectionSet] = []
        for boulder in boulders {
            if let index = sets.firstIndex(where: { $0.day == boulder.setOn }) {
                sets[index].boulders.append(boulder)
            } else {
                sets.append(SectionSet(day: boulder.setOn, boulders: [boulder]))
            }
        }
        return sets
    }

    /// "4 Dec", with the year only when it is another one.
    static func text(_ day: CalendarDay, today: CalendarDay = .today()) -> String {
        ActivityFormat.formatted(day.date, day.year == today.year ? "d MMM" : "d MMM yyyy", in: .gmt)
    }

    static func count(_ boulders: Int) -> String {
        switch boulders {
        case 0: "No boulders"
        case 1: "1 boulder"
        default: "\(boulders) boulders"
        }
    }
}
