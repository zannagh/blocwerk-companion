import SwiftUI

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
