import SwiftUI

/// "Write a comment..." and Post, as on the web. At most 1024 characters, which the server enforces too.
struct CommentComposer: View {
    let post: (String) -> Void

    @State private var text = ""

    private static let limit = 1024

    var body: some View {
        HStack(spacing: BWSpace.l) {
            BWInputField(title: "Write a comment...", text: $text)
                .submitLabel(.send)
                .onSubmit(send)
            Button("Post", action: send)
                .bwFont(.button)
                .foregroundStyle(.white)
                .padding(.vertical, 11)
                .padding(.horizontal, BWSpace.xxl)
                .background(.bwSecondaryTint, in: .rect(cornerRadius: BWRadius.small))
                .opacity(canPost ? 1 : 0.5)
                .disabled(!canPost)
        }
        .onChange(of: text) {
            if text.count > Self.limit {
                text = String(text.prefix(Self.limit))
            }
        }
    }

    private var canPost: Bool {
        !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func send() {
        guard canPost else {
            return
        }
        post(text.trimmingCharacters(in: .whitespacesAndNewlines))
        text = ""
    }
}
