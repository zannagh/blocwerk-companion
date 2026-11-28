import SwiftUI

/// The reader's best result on a boulder as one icon: a bolt for flashed, a check for sent, else the attempt count
/// (on a row) or the "tried" sign (by a title). Nothing without a log.
struct BoulderMarkIcon: View {
    let boulderId: UUID
    let mine: MineMarks
    var showsAttempts = false

    var body: some View {
        if mine.isFlashed(boulderId) {
            icon("bolt.fill", .bwLabelFlash, label: "Flashed")
        } else if mine.isSent(boulderId) {
            icon("checkmark", .bwLabelSend, label: "Sent")
        } else if let attempts = mine.tick(for: boulderId)?.attempts, attempts > 0 {
            if showsAttempts {
                Text("\(attempts)")
                    .bwFont(.chip)
                    .foregroundStyle(.bwLabelTry)
                    .accessibilityLabel("\(attempts) attempts")
            } else {
                icon("nosign", .bwLabelTry, label: "Attempted")
            }
        }
    }

    private func icon(_ symbol: String, _ colour: Color, label: String) -> some View {
        Image(systemName: symbol)
            .font(.system(size: 14, weight: .bold))
            .foregroundStyle(colour)
            .accessibilityLabel(label)
    }
}
