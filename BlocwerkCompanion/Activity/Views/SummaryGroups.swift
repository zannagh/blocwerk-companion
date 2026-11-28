import SwiftUI

/// The boulder, hangboard and pull-up groups of a day or an activity, each under its heading when it has rows.
struct SummaryGroups: View {
    let boulders: [BoulderAttemptSummary]
    let hangboard: [HangboardSession]
    let pullups: [PullupSession]
    var deleteHangboard: ((UUID) -> Void)?
    var deletePullups: ((UUID) -> Void)?

    var body: some View {
        group("Boulders", isEmpty: boulders.isEmpty) {
            ForEach(Array(boulders.enumerated()), id: \.offset) { BoulderSummaryRow(boulder: $0.element) }
        }
        group("Hangboard", isEmpty: hangboard.isEmpty) {
            ForEach(hangboard) { session in
                HangboardSummaryRow(session: session, onDelete: deleteHangboard.map { action in { action(session.id) } })
            }
        }
        group("Pull-ups", isEmpty: pullups.isEmpty) {
            ForEach(pullups) { session in
                PullupSummaryRow(session: session, onDelete: deletePullups.map { action in { action(session.id) } })
            }
        }
    }

    @ViewBuilder
    private func group(_ title: String, isEmpty: Bool, @ViewBuilder rows: () -> some View) -> some View {
        if !isEmpty {
            VStack(alignment: .leading, spacing: BWSpace.xs) {
                Text(title)
                    .bwFont(.small)
                    .fontWeight(.semibold)
                    .foregroundStyle(.bwTextSecondary)
                    .padding(.top, BWSpace.l)
                    .accessibilityAddTraits(.isHeader)
                rows()
            }
        }
    }
}
