import SwiftUI

/// A boulder of the day: its colour, name, grade and what is picked or was logged.
struct PastBoulderRow: View {
    let boulder: GymDayBoulder
    let picked: AscentType?
    let ask: () -> Void

    @Environment(\.prefersFontGrades) private var prefersFont

    var body: some View {
        Button(action: ask) {
            HStack(spacing: BWSpace.xl) {
                HoldColorDot(color: boulder.holdColor, size: 34)
                VStack(alignment: .leading, spacing: BWSpace.xs) {
                    Text(boulder.name).bwFont(.itemName).foregroundStyle(.bwTextHeading)
                    if !facts.isEmpty {
                        Text(facts).bwFont(.small).foregroundStyle(.bwTextSecondary)
                    }
                    if let result {
                        Text(result).bwFont(.small).foregroundStyle(.bwText)
                    }
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .padding(BWSpace.xl)
            .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.card))
            .overlay { RoundedRectangle(cornerRadius: BWRadius.card).strokeBorder(.bwBorderLight) }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(PastPicks.isDone(boulder))
        .opacity(PastPicks.isDone(boulder) ? 0.6 : 1)
    }

    private var facts: String {
        let grade = BoulderLevel.shown(grade: boulder.grade, level: boulder.level, usesFont: prefersFont)
            .map { boulder.level == nil ? $0 : "Level \($0)" }
        return [grade, boulder.isGone ? "gone" : nil].compactMap(\.self).joined(separator: " · ")
    }

    private var result: String? {
        picked.map { "Picked: \($0.rawValue)" } ?? boulder.loggedThatDay.map { "Logged that day: \($0.rawValue)" }
    }
}
