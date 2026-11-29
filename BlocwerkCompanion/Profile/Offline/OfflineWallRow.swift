import SwiftUI

/// One saved wall on the card: its name and size, whether it opens offline, what it holds and a way to remove it.
struct OfflineWallRow: View {
    let wall: OfflineWallUsage
    let remove: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.xs) {
            HStack(spacing: BWSpace.m) {
                Text(wall.name).bwFont(.body).foregroundStyle(.bwText)
                if wall.isReady {
                    BWChip(text: "Offline ready", kind: .success)
                }
                Spacer(minLength: 0)
                Text(OfflineStorageText.bytes(wall.bytes)).bwFont(.small).foregroundStyle(.bwTextSecondary).monospacedDigit()
            }
            HStack {
                Text(OfflineStorageText.breakdown(wall)).bwFont(.small).foregroundStyle(.bwTextSecondary)
                Spacer(minLength: 0)
                Button("Remove", action: remove).bwFont(.small).foregroundStyle(.bwAccent)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
