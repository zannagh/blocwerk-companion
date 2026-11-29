import Foundation

/// One member on the wall's leaderboard (`IProgressionService.GetWallLeaderboardAsync`).
struct WallLeaderboardEntry: Codable, Hashable, Identifiable, Sendable {
    let userId: UUID
    let name: String
    let avatarUrl: String?
    let hardestSendGrade: String?
    let hardestSendScore: Int
    let score: Int
    let volumeMinutes: Int

    var id: UUID { userId }

    /// The web's volume: "0 min", "45 min", "1.5 h".
    var volumeText: String {
        if volumeMinutes <= 0 {
            return "0 min"
        }
        if volumeMinutes < 60 {
            return "\(volumeMinutes) min"
        }
        let hours = Double(volumeMinutes) / 60
        return hours.formatted(.number.precision(.fractionLength(0...1)).locale(Locale(identifier: "en_US_POSIX"))) + " h"
    }
}
