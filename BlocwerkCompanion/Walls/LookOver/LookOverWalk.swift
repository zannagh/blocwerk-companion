import Foundation

/// The way through the missing holds on the photo: those open when it began, from the one asked for, and how far one
/// has come.
struct LookOverWalk: Equatable {
    let total: Int
    private(set) var ids: [UUID]
    private var at = 0

    init(_ ids: [UUID], startingAt start: UUID) {
        let from = ids.firstIndex(of: start) ?? 0
        self.ids = Array(ids[from...] + ids[..<from])
        total = ids.count
    }

    var current: UUID? {
        ids.indices.contains(at) ? ids[at] : nil
    }

    var number: Int {
        total - ids.count + at + 1
    }

    var canSkip: Bool {
        ids.count > 1
    }

    mutating func skip() {
        if canSkip {
            at = (at + 1) % ids.count
        }
    }

    /// Lets go of what is no longer open, and stands on the next one that is.
    mutating func keep(_ open: Set<UUID>) {
        let next = (ids.dropFirst(at) + ids.prefix(at)).first { open.contains($0) }
        ids = ids.filter { open.contains($0) }
        at = next.flatMap { ids.firstIndex(of: $0) } ?? 0
    }
}
