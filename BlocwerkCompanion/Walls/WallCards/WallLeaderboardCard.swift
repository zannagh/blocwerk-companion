import SwiftUI

/// The web's "Leaderboard" card on the members page: each member's hardest send, score and training volume,
/// sorted by score (highest first) or another column.
struct WallLeaderboardCard: View {
    let wallId: UUID

    @Environment(\.wallDataSource) private var source
    @State private var entries: [WallLeaderboardEntry]?
    @State private var failed = false
    @State private var sort = WallLeaderboardSort.score

    var body: some View {
        BWCard(title: "Leaderboard") {
            if let entries {
                if entries.isEmpty {
                    Text("No members yet.").bwFont(.small).foregroundStyle(.bwTextSecondary)
                } else {
                    Picker("Sort by", selection: $sort) {
                        ForEach(WallLeaderboardSort.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    header
                    ForEach(sort.sorted(entries)) { row($0) }
                }
            } else if failed {
                Text("The leaderboard is not available.").bwFont(.small).foregroundStyle(.bwTextSecondary)
            } else {
                BWLoadingText()
            }
        }
        .task(id: source?.cacheIdentity) {
            guard let source else {
                return
            }
            entries = try? await WallCards.service(for: source).leaderboard(wallId)
            failed = entries == nil
        }
    }

    private var header: some View {
        HStack {
            Text("Name").frame(maxWidth: .infinity, alignment: .leading)
            Text("Hardest").frame(width: 64, alignment: .trailing)
            Text("Score").frame(width: 56, alignment: .trailing)
            Text("Volume").frame(width: 64, alignment: .trailing)
        }
        .bwFont(.caption)
        .foregroundStyle(.bwTextSecondary)
    }

    private func row(_ entry: WallLeaderboardEntry) -> some View {
        NavigationLink(value: WallRoute.member(entry.userId, wallId: wallId)) {
            HStack {
                Text(entry.name).lineLimit(1).frame(maxWidth: .infinity, alignment: .leading).foregroundStyle(.bwTextHeading)
                Text(entry.hardestSendGrade ?? "—").frame(width: 64, alignment: .trailing)
                Text(verbatim: "\(entry.score)").frame(width: 56, alignment: .trailing)
                Text(entry.volumeText).frame(width: 64, alignment: .trailing)
            }
            .bwFont(.secondary)
            .foregroundStyle(.bwText)
            .monospacedDigit()
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(entry.name), hardest send \(entry.hardestSendGrade ?? "none"), score \(entry.score), volume \(entry.volumeText)")
    }
}
