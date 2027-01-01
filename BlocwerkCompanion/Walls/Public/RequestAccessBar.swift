import SwiftUI

/// The strip under a public wall: where the reader stands, and the way to ask. A reader who is signed out is only told
/// to sign in, and nothing is sent for them.
struct RequestAccessBar: View {
    let wallId: UUID
    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @Environment(ContractNoticeModel.self) private var contract: ContractNoticeModel?

    private var servesAccounts: Bool {
        DebugLaunch.sampleAccessClient != nil || contract?.served?.showsRequesterAccounts == true
    }

    var body: some View {
        Content(
            wallId: wallId,
            client: DebugLaunch.sampleAccessClient ?? (auth.state.isSignedIn ? instances.client : nil),
            servesAccounts: servesAccounts)
            .id(auth.state.isSignedIn)
    }

    private struct Content: View {
        @State private var model: AccessRequestModel
        @State private var asking = false
        private let servesAccounts: Bool

        init(wallId: UUID, client: APIClient?, servesAccounts: Bool) {
            self.servesAccounts = servesAccounts
            _model = State(initialValue: AccessRequestModel(wallId: wallId, client: client))
        }

        var body: some View {
            // In a stack of its own: before the first answer the row is empty, and a task on nothing never starts.
            VStack(spacing: 0) {
                // The row alone: the sheet keeps the reader's size.
                row
                    .dynamicTypeSize(...PublicWallFooter.largestText)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(BWSpace.xl)
                    .background(.bwBgSurface)
            }
                .task { await model.refresh() }
                .onChange(of: servesAccounts, initial: true) { model.servesAccounts = servesAccounts }
                .onChange(of: model.load) {
                    if model.load == .loaded(.alreadyMember) {
                        NotificationCenter.default.post(name: .wallJoined, object: model.wallId)
                    }
                }
                .sheet(isPresented: $asking) { RequestAccessSheet(model: model) }
        }

        @ViewBuilder
        private var row: some View {
            if !model.isSignedIn {
                note("Sign in to request access")
            } else {
                switch model.load {
                case .loaded(.canRequest):
                    Button("Request access") { asking = true }
                        .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
                case .loaded(.pending):
                    note("Your request is waiting for the wall's admins.")
                case .loaded(.notAccepted):
                    note("Not accepted")
                case .loaded(.alreadyMember):
                    note("You are a member of this wall.")
                case .loaded(.notTakingRequests):
                    note("This wall is not taking requests right now.")
                case .failed:
                    Button("Try again") { Task { await model.refresh() } }
                        .buttonStyle(BWSecondaryButtonStyle(compact: true))
                case .idle, .loading, .loaded(.unknown), .unavailable:
                    EmptyView()
                }
            }
        }

        private func note(_ text: String) -> some View {
            Text(text)
                .bwFont(.secondary)
                .foregroundStyle(.bwTextSecondary)
        }
    }
}
