import SwiftUI

/// A hangboard session: the edge, the sets and the weight.
struct HangboardSummaryRow: View {
    let session: HangboardSession
    var onDelete: (() -> Void)?

    var body: some View {
        SummaryRow(name: "\(session.edgeSizeMm) mm edge", onDelete: onDelete) {
            Text(ActivityFormat.hangboard(session))
        }
    }
}

/// A pull-up session: the sets and reps, and the weight.
struct PullupSummaryRow: View {
    let session: PullupSession
    var onDelete: (() -> Void)?

    var body: some View {
        SummaryRow(name: ActivityFormat.pullupName(session), onDelete: onDelete) {
            let weight = ActivityFormat.pullups(session)
            if !weight.isEmpty {
                Text(weight)
            }
        }
    }
}
