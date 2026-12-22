import SwiftUI

/// Once the instance has said who is signed in, writes that account on the reader's unsent uploads and training sessions:
/// they are found again after the next sign-in, which has another key.
struct UnsentOwnerRunner: ViewModifier {
    @Environment(AuthStore.self) private var auth
    @Environment(UploadCenter.self) private var uploads

    func body(content: Content) -> some View {
        content.onChange(of: auth.markReader, initial: true) { _, reader in
            uploads.signIn(reader)
            if let instance = auth.instance {
                TrainingDraftStore().signIn(reader, instance: WallCaches.partition(for: instance))
            }
        }
    }
}
