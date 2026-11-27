import SwiftUI

/// Prominent once enough of the wall is covered, plain before.
struct FinishButton: View {
    let canFinish: Bool
    let action: () -> Void

    var body: some View {
        if canFinish {
            Button("Finish", systemImage: "checkmark", action: action)
                .buttonStyle(.bwPrimary)
        } else {
            Button("Finish", systemImage: "checkmark", action: action)
                .buttonStyle(.bwSecondary)
        }
    }
}
