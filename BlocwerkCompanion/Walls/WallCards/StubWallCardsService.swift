import Foundation

/// The wall cards over the fixtures: a small leaderboard, a day of readings, and a look-over only with
/// `-bwLookOverSample YES`.
struct StubWallCardsService: WallCardsService {
    func leaderboard(_ wallId: UUID) async throws -> [WallLeaderboardEntry] {
        [
            WallLeaderboardEntry(userId: UUID(), name: "Sam Sender", avatarUrl: nil, hardestSendGrade: "7A", hardestSendScore: 700, score: 1840, volumeMinutes: 610),
            WallLeaderboardEntry(userId: UUID(), name: "Jo Crimper", avatarUrl: nil, hardestSendGrade: "6C+", hardestSendScore: 650, score: 1210, volumeMinutes: 95),
            WallLeaderboardEntry(userId: UUID(), name: "Robin Dyno", avatarUrl: nil, hardestSendGrade: nil, hardestSendScore: 0, score: 0, volumeMinutes: 40),
        ]
    }

    func temperature(_ wallId: UUID, range: WallTemperatureRange) async throws -> WallTemperature {
        let end = Date()
        let buckets = (0..<120).compactMap { index -> WallTemperatureBucket? in
            guard index % 37 != 0 else {
                return nil
            }
            let value = 17 + 3 * sin(Double(index) / 19)
            return WallTemperatureBucket(
                bucketStart: end.addingTimeInterval(Double(index - 120) * 720), averageCelsius: value,
                minCelsius: value - 0.4, maxCelsius: value + 0.4, sampleCount: 6)
        }
        return WallTemperature(
            latestCelsius: buckets.last?.averageCelsius, latestAt: end.addingTimeInterval(-300), range: range.rawValue,
            from: end.addingTimeInterval(-86_400), to: end, bucketSeconds: 720, buckets: buckets)
    }

    func lookOver(_ wallId: UUID) async throws -> WallLookOver {
        WallLookOver(
            pending: DebugLaunch.lookOverSample, openFindings: DebugLaunch.lookOverOpen ?? 3, canLookOver: !DebugLaunch.lookOverAsMember,
            bouldersMarked: 2, moreBoulders: 1, missingHolds: 1, uncheckedHolds: DebugLaunch.lookOverUnchecked)
    }

    func finishLookOver(_ wallId: UUID) async throws -> WallLookOver? {
        nil
    }
}
