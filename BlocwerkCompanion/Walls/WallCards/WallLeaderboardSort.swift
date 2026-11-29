import Foundation

/// The leaderboard's columns to sort by; numbers sort highest first, names A to Z, as the web's first click does.
enum WallLeaderboardSort: String, CaseIterable, Identifiable {
    case score = "Score"
    case hardestSend = "Hardest send"
    case volume = "Volume"
    case name = "Name"

    var id: String { rawValue }

    func sorted(_ entries: [WallLeaderboardEntry]) -> [WallLeaderboardEntry] {
        switch self {
        case .score: entries.sorted { $0.score > $1.score }
        case .hardestSend: entries.sorted { $0.hardestSendScore > $1.hardestSendScore }
        case .volume: entries.sorted { $0.volumeMinutes > $1.volumeMinutes }
        case .name: entries.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        }
    }
}
