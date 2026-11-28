import SwiftUI

/// The reader's own marks and log on the boulder, read-only: project and favourite where the web page has its
/// toggles, and the attempts and result where it has its log. Nothing without marks.
struct BoulderMineCard: View {
    let boulderId: UUID
    let mine: MineMarks

    var body: some View {
        let tick = mine.tick(for: boulderId)
        if mine.isProject(boulderId) || mine.isFavourite(boulderId) || tick != nil {
            VStack(alignment: .leading, spacing: BWSpace.l) {
                HStack(spacing: BWSpace.l) {
                    if mine.isProject(boulderId) {
                        mark("Project", symbol: "flag.fill")
                    }
                    if mine.isFavourite(boulderId) {
                        mark("Favorite", symbol: "star.fill")
                    }
                }
                if let tick {
                    Text(log(tick))
                        .bwFont(.secondary)
                        .foregroundStyle(.bwText)
                }
            }
        }
    }

    private func mark(_ title: String, symbol: String) -> some View {
        Label(title, systemImage: symbol)
            .bwFont(.button)
            .foregroundStyle(.bwAccent)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(.bwAccentSoft, in: .rect(cornerRadius: BWRadius.md))
            .overlay { RoundedRectangle(cornerRadius: BWRadius.md).strokeBorder(.bwAccent) }
    }

    private func log(_ tick: MineDocumentTick) -> String {
        let attempts = tick.attempts == 1 ? "1 attempt" : "\(tick.attempts) attempts"
        let result = tick.flashed ? "flashed" : tick.sent ? "sent" : "not sent yet"
        return "Your log: \(attempts), \(result) · last \(RelativeTime.text(tick.lastAt))"
    }
}
