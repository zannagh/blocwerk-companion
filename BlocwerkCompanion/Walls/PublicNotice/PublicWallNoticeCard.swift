import SwiftUI

/// The website's notice that a wall of yours is open to visitors, above the walls. Nothing has to be decided.
struct PublicWallNoticeCard: View {
    let notice: PublicWallNotice
    let model: PublicWallNoticeModel
    let owner: String?

    @Environment(\.openPublicSharing) private var openPublicSharing

    private static let failure = "That didn't work. Please try again."

    var body: some View {
        BWCard(title: notice.title) {
            Text(notice.text)
                .bwFont(.secondary)
                .foregroundStyle(.bwText)
            if let openPublicSharing {
                Button(action: openPublicSharing) {
                    Text("See what visitors see of you")
                        .bwFont(.secondary)
                        .underline()
                        .foregroundStyle(.bwAccent)
                        .multilineTextAlignment(.leading)
                        .frame(minHeight: 44)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
            Button("Got it") { Task { await model.close(for: owner) } }
                .buttonStyle(BWSecondaryButtonStyle())
                .disabled(model.isClosing)
            FieldError(text: model.hasFailed ? Self.failure : nil)
        }
        .onChange(of: model.hasFailed) { _, failed in
            if failed {
                AccessibilityNotification.Announcement(Self.failure).post()
            }
        }
    }
}
