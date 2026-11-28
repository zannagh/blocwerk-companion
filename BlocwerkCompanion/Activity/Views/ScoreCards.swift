import SwiftUI

/// Boulder, Training and Activities: the three numbers over the charts. The last one swipes to the list.
struct ScoreCards: View {
    let progression: Progression
    let activityCount: Int
    let showAll: () -> Void

    var body: some View {
        HStack(spacing: BWSpace.xl) {
            ScoreCard(label: "Boulder", value: progression.boulderScore, note: progression.boulderGrade.map { "~\($0)" })
            ScoreCard(label: "Training", value: progression.trainingScore, note: nil)
            Button(action: showAll) {
                ScoreCard(label: "Activities", value: Double(activityCount), note: "view all →")
            }
            .buttonStyle(.plain)
        }
    }
}

struct ScoreCard: View {
    let label: String
    let value: Double
    let note: String?

    var body: some View {
        VStack(spacing: BWSpace.xs) {
            Text(label).bwFont(.overline).foregroundStyle(.bwTextSecondary)
            Text(String(Int(value.rounded())))
                .bwFont(.stat)
                .monospacedDigit()
                .foregroundStyle(.bwTextHeading)
            Text(note ?? " ").bwFont(.small).fontWeight(.semibold).foregroundStyle(.bwAccent)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, BWSpace.xxl)
        .padding(.horizontal, BWSpace.m)
        .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.card))
        .bwShadow(.md)
        .accessibilityElement(children: .combine)
    }
}
