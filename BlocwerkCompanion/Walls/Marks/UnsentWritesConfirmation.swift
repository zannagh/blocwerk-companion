import SwiftUI

/// Asks before a sign-out that would throw away writes this iPhone has not sent yet; signs out at once otherwise.
struct UnsentWritesConfirmation: ViewModifier {
    @Binding var instance: URL?
    let signOut: (URL) -> Void

    @State private var unsent = 0
    @State private var asks = false

    func body(content: Content) -> some View {
        content
            .onChange(of: instance) {
                guard let instance else {
                    return
                }
                unsent = MarkQueues.unsentCount(for: instance)
                    + PanelPhotoStore.photoCount(partition: WallCaches.partition(for: instance))
                if unsent == 0 {
                    finish(instance)
                } else {
                    asks = true
                }
            }
            .confirmationDialog(title, isPresented: $asks, titleVisibility: .visible) {
                Button("Sign out and delete them", role: .destructive) {
                    if let instance {
                        finish(instance)
                    }
                }
                Button("Cancel", role: .cancel) { instance = nil }
            } message: {
                Text("Ascents, marks and comments that were not sent yet, and all panel photos kept on this iPhone, will be lost.")
            }
    }

    private var title: String {
        unsent == 1 ? "1 change has not been sent" : "\(unsent) changes have not been sent"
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
