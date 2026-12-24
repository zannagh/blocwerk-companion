import SwiftUI

/// A blocked account and *Unblock*, which lets it ask again at once.
struct BlockedRequesterRow: View {
    let person: BlockedRequester
    let unblock: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            VStack(alignment: .leading, spacing: BWSpace.xs) {
                Text(person.name).bwFont(.button).foregroundStyle(.bwTextHeading)
                Text(detail).bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
            Button("Unblock", action: unblock)
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
                .accessibilityLabel("Unblock \(person.name)")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .bwCard(padding: BWSpace.xl)
    }

    private var detail: String {
        let age = JoinRequest.accountAge(days: person.accountAgeDays)
        return person.blockedAt.map { "\(age) · blocked \(RelativeTime.text($0))" } ?? age
    }
}
