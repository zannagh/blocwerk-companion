import Foundation

/// The boulder list's filters and sort, remembered on this device per wall and account, as the web keeps them in a
/// cookie: the sort, the grade range and the own and meta filters; not the search (a passing lookup) nor the
/// browser's card. A wall left at the defaults is forgotten; at most the 12 walls used last are kept. An account's go when
/// it signs out here or its key stops working (a deleted account shows as that).
struct BoulderFilterMemory {
    var defaults: UserDefaults = .standard

    static let key = "bwBoulderFilters"
    static let maxWalls = 12

    /// What one wall keeps.
    struct Saved: Codable, Equatable {
        var sort: String
        var gradeMin: String?
        var gradeMax: String?
        var attempted = false
        var done = false
        var notDone = false
        var favourites = false
        var createdByMe = false
        var hasBetaVideo = false
        var needsReview = false
        /// When it was written, for the 12-wall cap.
        var usedAt = Date()
    }

    func restore(into filter: inout BoulderFilter, wall: UUID, user: UUID) {
        guard let saved = all()[Self.entry(wall: wall, user: user)] else {
            return
        }
        filter.sort = BoulderSort(rawValue: saved.sort) ?? .newest
        filter.gradeMin = saved.gradeMin
        filter.gradeMax = saved.gradeMax
        filter.attempted = saved.attempted
        filter.done = saved.done
        filter.notDone = saved.notDone
        filter.favourites = saved.favourites
        filter.createdByMe = saved.createdByMe
        filter.hasBetaVideo = saved.hasBetaVideo
        filter.needsReview = saved.needsReview
    }

    func remember(_ filter: BoulderFilter, wall: UUID, user: UUID) {
        var walls = all()
        let entry = Self.entry(wall: wall, user: user)
        let saved = Self.saved(from: filter)
        if Self.isDefault(saved) {
            guard walls.removeValue(forKey: entry) != nil else {
                return
            }
        } else {
            if let known = walls[entry], Self.same(known, saved) {
                return
            }
            walls[entry] = saved
            let oldest = walls.sorted { $0.value.usedAt > $1.value.usedAt }.dropFirst(Self.maxWalls).map(\.key)
            oldest.forEach { walls.removeValue(forKey: $0) }
        }
        defaults.set(try? JSONEncoder().encode(walls), forKey: Self.key)
    }

    /// Forgets the account's filters on every wall. Nil: who leaves is not known (the app was never online since it started,
    /// or the instance is not the active one), so everybody's go but those of `staying`, who is still signed in.
    func forget(_ account: UUID?, staying: UUID? = nil) {
        let walls = all()
        let kept = walls.filter { entry, _ in
            if let account {
                return !entry.hasPrefix(Self.prefix(account))
            }
            return staying.map { entry.hasPrefix(Self.prefix($0)) } ?? false
        }
        guard kept.count != walls.count else {
            return
        }
        if kept.isEmpty {
            defaults.removeObject(forKey: Self.key)
        } else {
            defaults.set(try? JSONEncoder().encode(kept), forKey: Self.key)
        }
    }

    private func all() -> [String: Saved] {
        guard let data = defaults.data(forKey: Self.key) else {
            return [:]
        }
        return (try? JSONDecoder().decode([String: Saved].self, from: data)) ?? [:]
    }

    private static func entry(wall: UUID, user: UUID) -> String {
        prefix(user) + wall.uuidString
    }

    private static func prefix(_ user: UUID) -> String {
        "\(user.uuidString)/"
    }

    private static func saved(from filter: BoulderFilter) -> Saved {
        Saved(
            sort: filter.sort.rawValue, gradeMin: filter.gradeMin, gradeMax: filter.gradeMax, attempted: filter.attempted,
            done: filter.done, notDone: filter.notDone, favourites: filter.favourites, createdByMe: filter.createdByMe,
            hasBetaVideo: filter.hasBetaVideo, needsReview: filter.needsReview)
    }

    private static func isDefault(_ saved: Saved) -> Bool {
        same(saved, Self.saved(from: BoulderFilter()))
    }

    private static func same(_ lhs: Saved, _ rhs: Saved) -> Bool {
        var lhs = lhs
        lhs.usedAt = rhs.usedAt
        return lhs == rhs
    }
}
