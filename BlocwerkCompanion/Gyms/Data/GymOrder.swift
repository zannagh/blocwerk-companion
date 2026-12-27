import Foundation

/// How the web orders a reader's gyms: the home gym first, then the starred by name, then the others as they came.
enum GymOrder {
    /// The starred gyms: the home gym first, the rest by name.
    static func favourites(in gyms: [Gym], home: UUID?) -> [Gym] {
        gyms.filter(\.isStarred).sorted { a, b in
            if (a.id == home) != (b.id == home) {
                return a.id == home
            }
            return a.name.caseInsensitiveCompare(b.name) == .orderedAscending
        }
    }

    /// The gyms that are not starred; the home gym, if it is one of them, first.
    static func others(in gyms: [Gym], home: UUID?) -> [Gym] {
        let rest = gyms.filter { !$0.isStarred }
        return rest.filter { $0.id == home } + rest.filter { $0.id != home }
    }
}
