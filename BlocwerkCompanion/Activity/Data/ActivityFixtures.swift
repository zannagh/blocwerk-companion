import Foundation

/// The numbers behind `FixtureActivityService`: a few months of a climber's log.
enum ActivityFixtures {
    static let wallId = UUID(uuidString: "6B1B0C2E-1111-4A6F-9C11-00000000A001")!
    static let sessionId = UUID(uuidString: "6B1B0C2E-1111-4A6F-9C11-00000000A002")!

    /// A weekly rating that climbs with a dip, as a 60-day window would draw it.
    static func progression(now: Date) -> Progression {
        let scores: [Double?] = [6330, 6330, 6500, nil, 6500, 6670, 6670, 6830, 6830, 7000]
        let volumes: [Double] = [95, 60, 120, 0, 80, 140, 110, 90, 150, 105]
        let today = CalendarDay.today(now: now)
        let buckets = scores.indices.map { index -> ProgressionBucket in
            let end = today.adding(days: -7 * (scores.count - 1 - index))
            let start = end.adding(days: -6)
            return ProgressionBucket(
                start: start, end: end, label: String(format: "%02d.%02d", end.day, end.month),
                boulderScore: scores[index], boulderGrade: scores[index].map(grade(for:)),
                trainingScore: index == 3 ? nil : Double(40 + index * 6),
                volumeMinutes: volumes[index])
        }
        return Progression(
            boulderScore: 6830, boulderGrade: "6C+", trainingScore: 58, windowDays: 60, groupBy: "Week", buckets: buckets)
    }

    /// One rating per sample activity; some stay unrated.
    private static let efforts: [Int?] = [7, nil, 9, 3, 5, nil, 4, 6, nil]
    private static let ratings: [Int?] = [4, nil, 5, nil, 3, nil, nil, 2, nil]

    static func activities(now: Date) -> [ActivitySummary] {
        let today = CalendarDay.today(now: now)
        let rows: [(Int, Int, Int, Int, Int, String?)] = [
            (0, 95, 9, 1, 0, "Home Wall"), (2, 70, 6, 0, 1, "Home Wall"), (4, 120, 12, 0, 0, "Home Wall"),
            (7, 45, 0, 2, 1, nil), (9, 85, 8, 0, 0, "Home Wall"), (12, 105, 10, 1, 0, "Home Wall"),
            (14, 60, 5, 0, 0, "Home Wall"), (17, 90, 7, 0, 1, "Home Wall"),
            // A typed length and nothing ticked: "Tick climbs" is offered there.
            (20, 55, 0, 0, 0, nil),
        ]
        return rows.enumerated().map { index, row in
            let day = today.adding(days: -row.0)
            return ActivitySummary(
                id: id(index), date: day, startedAt: now.addingTimeInterval(Double(-row.0 * 86_400 - 3_600)),
                durationMinutes: row.1, boulderCount: row.2, hangboardCount: row.3, pullupCount: row.4,
                wallName: row.5, effort: ActivityEffort(rating: efforts[index]),
                sessionRating: SessionRating(rating: ratings[index]))
        }
    }

    static func detail(of activityId: UUID, now: Date) -> ActivityDetail? {
        guard let index = (0..<9).first(where: { id($0) == activityId }) else {
            return nil
        }
        let summary = activities(now: now)[index]
        return ActivityDetail(
            id: summary.id, startedAt: summary.startedAt, durationMinutes: summary.durationMinutes,
            durationIsManual: index == 1 || index == 8,
            boulders: [
                BoulderAttemptSummary(boulderName: "Blue Tape Traverse", grade: "6B", bestResult: "Flash", attemptCount: 1),
                BoulderAttemptSummary(boulderName: "Slab Dance", grade: "6C", bestResult: "Send", attemptCount: 3),
                BoulderAttemptSummary(boulderName: "Overhang Project", grade: "7A", bestResult: "Attempt", attemptCount: 5),
            ].prefix(summary.boulderCount == 0 ? 0 : 3).map { $0 },
            hangboard: (0..<summary.hangboardCount).map {
                HangboardSession(
                    id: id(20 + $0), edgeSizeMm: 20, additionalWeightKg: 5, durationSeconds: 42, sets: 6,
                    timestamp: summary.startedAt, notes: nil)
            },
            pullups: (0..<summary.pullupCount).map {
                PullupSession(
                    id: id(30 + $0), repetitions: 24, additionalWeightKg: 0, sets: 4, timestamp: summary.startedAt,
                    notes: nil)
            },
            wallName: summary.wallName, effort: summary.effort)
    }

    /// A deterministic scatter: most days empty, a climbing rhythm of two or three a week.
    static func grid(today: CalendarDay) -> [DayActivity] {
        let days = ActivityPaths.gridWeeks * 7
        return (0...days).map { offset in
            let day = today.adding(days: offset - days)
            let seed = (offset * 37 + (offset / 7) * 11) % 10
            let intensity = seed < 4 ? 0 : (seed < 7 ? 1 : (seed < 9 ? 2 : 3 + offset % 2))
            return DayActivity(date: day, intensity: offset > days - 30 || offset % 3 != 0 ? intensity : 0)
        }
    }

    static func id(_ index: Int) -> UUID {
        UUID(uuidString: String(format: "6B1B0C2E-1111-4A6F-9C11-%012d", 100 + index))!
    }

    private static func grade(for score: Double) -> String {
        let table: [(Double, String)] = [(6330, "6B"), (6500, "6B+"), (6670, "6C"), (6830, "6C+"), (7000, "7A")]
        return table.min { abs($0.0 - score) < abs($1.0 - score) }?.1 ?? "6C"
    }
}
