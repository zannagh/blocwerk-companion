import SwiftUI

/// One blocked person: name, since when, and Unblock.
struct BlockedPersonRow: View {
    let person: BlockedPerson
    let isWorking: Bool
    let unblock: () -> Void

    var body: some View {
        HStack(spacing: BWSpace.xl) {
            VStack(alignment: .leading, spacing: BWSpace.xxs) {
                Text(person.name).bwFont(.body).foregroundStyle(.bwText)
                Text("Blocked \(RelativeTime.text(person.blockedAt))").bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
            Spacer(minLength: 0)
            Button(action: unblock) {
                if isWorking {
                    ProgressView()
                } else {
                    Text("Unblock")
                }
            }
            .buttonStyle(BWSecondaryButtonStyle(compact: true))
            .disabled(isWorking)
            .accessibilityLabel("Unblock \(person.name)")
        }
        .padding(.vertical, BWSpace.m)
        .padding(.horizontal, BWSpace.xl)
        .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.small))
    }
}
