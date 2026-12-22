import SwiftUI

/// Asks before a sign-out that would throw away writes this iPhone has not sent yet, or leave Health times on the
/// instance that were switched off; signs out at once otherwise.
struct UnsentWritesConfirmation: ViewModifier {
    @Binding var instance: URL?
    let signOut: (URL) -> Void

    @Environment(AuthStore.self) private var auth
    @Environment(UploadCenter.self) private var uploads
    @State private var unsent = 0
    @State private var keepsHealth = false
    @State private var asks = false
    @State private var isChecking = false
    /// The host whose key could not be read, so that nobody can say whose changes wait there.
    @State private var unreadable: String?

    func body(content: Content) -> some View {
        content
            // A pending Health switch-off is sent first, which can take as long as the instance does not answer.
            .disabled(isChecking)
            .overlay {
                if isChecking {
                    ProgressView("Signing out…")
                        .padding(BWSpace.xl)
                        .background(.regularMaterial, in: .rect(cornerRadius: BWSpace.m))
                }
            }
            .onChange(of: instance) {
                if let instance {
                    Task { await check(instance) }
                }
            }
            .confirmationDialog(title, isPresented: $asks, titleVisibility: .visible) {
                Button(unsent == 0 ? "Sign out anyway" : "Sign out and delete them", role: .destructive) {
                    if let instance {
                        finish(instance)
                    }
                }
                Button("Cancel", role: .cancel) { instance = nil }
            } message: {
                Text(message)
            }
            .alert("Not signed out", isPresented: Binding(get: { unreadable != nil }, set: { if !$0 { unreadable = nil } })) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(Self.unreadableText(host: unreadable ?? ""))
            }
    }

    static func unreadableText(host: String) -> String {
        "Changes that were not sent yet or panel photos wait for \(host), and this iPhone could not read your sign-in there to see which are "
            + "yours. Nothing was deleted. Switch to \(host) first, then sign out. If it says you are not signed in there, "
            + "sign in again first."
    }

    private func check(_ instance: URL) async {
        isChecking = true
        keepsHealth = !(await auth.finishHealthSwitchOff(for: instance))
        isChecking = false
        let partition = WallCaches.partition(for: instance)
        guard let reader = try? await auth.leavingReader(on: instance, uploadsWait: uploads.hasUnsent(on: partition)) else {
            unreadable = instance.host() ?? instance.absoluteString
            self.instance = nil
            return
        }
        unsent = MarkQueues.unsentCount(for: instance, reader: reader.marks)
            + PanelPhotoStore.photoCount(partition: partition, of: reader.photos)
            + TrainingDraftStore().unsentCount(instance: partition, reader: reader.marks)
            + uploads.unsentCount(on: partition, reader: reader.marks)
        if unsent == 0, !keepsHealth {
            finish(instance)
        } else {
            asks = true
        }
    }

    private var title: String {
        switch unsent {
        case 0: "Health times not deleted yet"
        case 1: "1 change has not been sent"
        default: "\(unsent) changes have not been sent"
        }
    }

    private var message: String {
        let writes = "What you logged, wrote or added on this device and is not sent yet will be lost: ascents, marks, comments, "
            + "training sessions, videos and photos. What belongs to other accounts stays."
        return [unsent > 0 ? writes : nil, keepsHealth ? HealthMessage.leftOnInstance : nil]
            .compactMap { $0 }
            .joined(separator: " ")
    }

    private func finish(_ instance: URL) {
        self.instance = nil
        signOut(instance)
    }
}

extension View {
    /// Set `instance` to sign out of it; a confirmation comes first when writes would be lost.
    func confirmsUnsentWrites(signingOutOf instance: Binding<URL?>, signOut: @escaping (URL) -> Void) -> some View {
        modifier(UnsentWritesConfirmation(instance: instance, signOut: signOut))
    }
}
