import SwiftUI

/// One request: the name, how old the account is, the note, the four decisions and Report. Only the block asks again.
struct JoinRequestRow: View {
    let request: JoinRequest
    let isWorking: Bool
    /// A block can be taken back on this page; otherwise only on the website.
    let canUnblock: Bool
    let decide: (JoinRequestDecision) -> Void
    let report: () -> Void

    @State private var asksBlock = false

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            HStack(alignment: .top, spacing: BWSpace.m) {
                VStack(alignment: .leading, spacing: BWSpace.xs) {
                    Text(request.name).bwFont(.button).foregroundStyle(.bwTextHeading)
                    if request.nameIsTheirOwnChoice {
                        BWBadge(text: "name they gave", kind: .info)
                    }
                    Text("\(request.accountAge) · asked \(RelativeTime.text(request.createdAt))")
                        .bwFont(.small)
                        .foregroundStyle(.bwTextSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Button(action: report) {
                    Text("Report")
                        .bwFont(.small)
                        .foregroundStyle(.bwTextSecondary)
                        .frame(minWidth: 44, minHeight: 44, alignment: .topTrailing)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Report the request of \(request.name)")
            }
            if let email = request.email {
                RequesterAddress(email: email, isConfirmed: request.emailConfirmed != false,
                    copyLabel: "Copy the address of \(request.name)")
            }
            if let note = request.note, !note.isEmpty {
                Text("“\(note)”").bwFont(.body).foregroundStyle(.bwText)
            }
            ViewThatFits(in: .horizontal) {
                HStack(spacing: BWSpace.m) { approvals }
                VStack(alignment: .leading, spacing: BWSpace.m) { approvals }
            }
            ViewThatFits(in: .horizontal) {
                HStack(spacing: BWSpace.m) { refusals }
                VStack(alignment: .leading, spacing: BWSpace.m) { refusals }
            }
            if isWorking {
                ProgressView()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .bwCard(padding: BWSpace.xl)
        .confirmationDialog(
            "Decline this request and block this account from asking this wall again?", isPresented: $asksBlock,
            titleVisibility: .visible
        ) {
            Button("Decline and block", role: .destructive) { decide(.declineAndBlock) }
        } message: {
            Text(canUnblock ? "You can unblock it here later." : "You can unblock it later in the wall settings on the website.")
        }
    }

    @ViewBuilder
    private var approvals: some View {
        Button("Approve as member") { decide(.approve) }
            .buttonStyle(BWPrimaryButtonStyle(compact: true))
            .accessibilityLabel("Approve \(request.name) as member")
        Button("Approve as guest") { decide(.approveAsGuest) }
            .buttonStyle(BWSecondaryButtonStyle(compact: true))
            .accessibilityLabel("Approve \(request.name) as guest")
    }

    @ViewBuilder
    private var refusals: some View {
        Button("Decline") { decide(.decline) }
            .buttonStyle(BWSecondaryButtonStyle(compact: true))
            .accessibilityLabel("Decline \(request.name)")
        Button("Decline and block") { asksBlock = true }
            .buttonStyle(BWDangerButtonStyle(compact: true))
            .accessibilityLabel("Decline and block \(request.name)")
    }
}
