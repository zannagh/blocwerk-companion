import SwiftUI

/// The reader's log on the boulder: attempts, result and when. Nothing before the first go.
struct BoulderMineCard: View {
    let boulderId: UUID
    let mine: MineMarks

    var body: some View {
        let tick = mine.tick(for: boulderId)
        if let tick {
            Text(log(tick))
                .bwFont(.secondary)
                .foregroundStyle(.bwText)
        }
    }

    private func log(_ tick: MineDocumentTick) -> String {
        let attempts = tick.attempts == 1 ? "1 attempt" : "\(tick.attempts) attempts"
        let result = tick.flashed ? "flashed" : tick.sent ? "sent" : "not sent yet"
        return "Your log: \(attempts), \(result) · last \(RelativeTime.text(tick.lastAt))"
    }
}
