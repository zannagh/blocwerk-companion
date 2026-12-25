import SwiftUI

/// The strip under a public wall: where the reader stands, and the way to ask. A reader who is signed out is only told
/// to sign in, and nothing is sent for them.
struct RequestAccessBar: View {
    let wallId: UUID
    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth

    var body: some View {
        Content(
            wallId: wallId,
            client: DebugLaunch.sampleAccessClient ?? (auth.state.isSignedIn ? instances.client : nil))
            .id(auth.state.isSignedIn)
    }

    private struct Content: View {
        @State private var model: AccessRequestModel
        @State private var asking = false

        init(wallId: UUID, client: APIClient?) {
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

/// An optional note to the wall's admins, and the name to show them. The limits are the server's.
struct RequestAccessSheet: View {
    @Bindable var model: AccessRequestModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: BWSpace.xl) {
                HStack {
                    Text("Request access")
                        .bwFont(.sectionTitle)
                        .foregroundStyle(.bwTextHeading)
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    Button("Close", systemImage: "xmark") { dismiss() }
                        .labelStyle(.iconOnly)
                        .foregroundStyle(.bwTextSecondary)
                        .disabled(model.isSending)
                }
                if let message = model.message {
                    BWNotice(text: message, kind: .warning)
                }
                field("Note (optional)", text: $model.note, prompt: "Why you would like to join", lines: 3...6)
                field("Name to show the admins (optional)", text: $model.shownName, prompt: "Your first name", lines: 1...1)
                Text("The admins see this name only when your account does not share its info on public walls.")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
                Button {
                    Task {
                        if await model.send() {
                            dismiss()
                        }
                    }
                } label: {
                    if model.isSending {
                        ProgressView().tint(.bwOnAccent)
                    } else {
                        Text("Send request")
                    }
                }
                .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
                .disabled(model.isSending)
            }
            .padding(BWSpace.xxxl)
        }
        .presentationBackground(.bwBgSurface)
        .presentationDetents([.large])
        .interactiveDismissDisabled(model.isSending)
    }

    private func field(_ title: String, text: Binding<String>, prompt: String, lines: ClosedRange<Int>) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            Text(title)
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
            TextField(prompt, text: text, axis: .vertical)
                .lineLimit(lines)
                .bwFont(.body)
                .padding(BWSpace.l)
                .background(.bwInputBg, in: .rect(cornerRadius: BWRadius.md))
                .overlay { RoundedRectangle(cornerRadius: BWRadius.md).strokeBorder(.bwBorder) }
        }
    }
}
