import SwiftUI

/// Once the instance has said who is signed in, writes that account on the reader's unsent uploads, scans, wall photos and training sessions:
/// they are found again after the next sign-in, which has another key.
struct UnsentOwnerRunner: ViewModifier {
    @Environment(AuthStore.self) private var auth
    @Environment(UploadCenter.self) private var uploads
    @Environment(ScanUploadCenter.self) private var scanUploads
    @Environment(CaptureController.self) private var capture
    @Environment(InstanceStore.self) private var instances

    func body(content: Content) -> some View {
        content.onChange(of: auth.markReader, initial: true) { _, reader in
            capture.scanOwner = auth.instance.flatMap {
                reader.isKnown ? ScanOwner(reader, instance: WallCaches.partition(for: $0), host: $0.host()) : nil
            }
            if let instance = auth.instance.map(WallCaches.partition(for:)) {
                uploads.signIn(reader, instance: instance)
                if auth.state.isSignedIn {
                    PanelPhotoStore.signIn(auth.panelPhotoOwner, partition: instance)
                }
                TrainingDraftStore().signIn(reader, instance: instance)
                scanUploads.signIn(reader, client: reader.isKnown && DebugLaunch.scanSample == nil ? instances.client : nil)
            }
        }
    }
}
