import Foundation

/// The boulders picked for a session that is being added: one result each.
struct PastPicks: Equatable, Sendable {
    /// In the order they were picked.
    private(set) var all: [PastPick] = []

    var count: Int { all.count }
    var isEmpty: Bool { all.isEmpty }

    func type(of boulderId: UUID) -> AscentType? {
        all.first { $0.boulder.id == boulderId }?.type
    }

    mutating func set(_ boulder: GymDayBoulder, _ type: AscentType) {
        let pick = PastPick(boulder: boulder, type: type)
        if let index = all.firstIndex(where: { $0.boulder.id == boulder.id }) {
            all[index] = pick
        } else {
            all.append(pick)
        }
    }

    mutating func remove(_ boulderId: UUID) {
        all.removeAll { $0.boulder.id == boulderId }
    }

    mutating func clear() {
        all = []
    }

    /// Drops what did not hang that day, and what was sent or flashed on it already.
    mutating func keepOnly(_ day: GymDay) {
        let there = Set(day.boulders.filter { !Self.isDone($0) }.map(\.id))
        all.removeAll { !there.contains($0.boulder.id) }
    }

    /// Whether nothing more can be said about it for that day.
    static func isDone(_ boulder: GymDayBoulder) -> Bool {
        boulder.loggedThatDay == .send || boulder.loggedThatDay == .flash
    }

    /// Sorted by boulder, so the same picks are the same request whatever their order.
    var request: [PastSessionBoulder] {
        all.map { PastSessionBoulder(boulderId: $0.boulder.id, type: $0.type) }
            .sorted { $0.boulderId.uuidString < $1.boulderId.uuidString }
    }

    /// The picks as the session's list shows them.
    func summaries(usesFont: Bool) -> [BoulderAttemptSummary] {
        all.map {
            BoulderAttemptSummary(
                boulderName: $0.boulder.name, grade: $0.boulder.grade.map { GradeScale.label($0, usesFont: usesFont) },
                bestResult: $0.type.rawValue, attemptCount: 1)
        }
    }
}
