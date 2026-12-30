import Foundation

/// What is sent about a boulder of a section: to add one, or what it is from now on. In a change, a name, day or rule
/// that is left out is cleared, and a grade that is left out stays.
struct SectionBoulderInput: Encodable, Equatable, Sendable {
    /// The replay key of an add; a change takes none.
    var clientRequestId: UUID?
    var grade: String?
    /// In a gym with its own grades; the grade may then be left out.
    var levelId: UUID?
    /// See `SectionColor`.
    var holdColor: String
    var name: String?
    var setOn: CalendarDay?
    var rule: String?
    /// The gym's word, both lists together; left out, they stay.
    var styles: [String]?
    var holdTypes: [String]?
    /// Its place on the gym's map; left out of a change, it stays.
    var place: GymMapPoint?
    /// True in a change takes the boulder off the map.
    var clearPlace: Bool?

    /// The same boulder, whatever the key.
    func describesTheSame(as other: SectionBoulderInput) -> Bool {
        var other = other
        other.clientRequestId = clientRequestId
        return self == other
    }
}
