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
