import SwiftUI

/// Prominent once enough of the wall is covered or all stages are done, plain before.
struct FinishButton: View {
    let isProminent: Bool
    let action: () -> Void

    var body: some View {
        if isProminent {
            Button("Finish", systemImage: "checkmark", action: action)
                .buttonStyle(.bwPrimary)
        } else {
            Button("Finish", systemImage: "checkmark", action: action)
                .buttonStyle(.bwSecondary)
        }
    }
}
