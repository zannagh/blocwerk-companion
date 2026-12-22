import SwiftUI

/// Uploads one saved scan: the setup (wall, panel photos, mobile data) before it starts, its progress after.
struct ScanUploadSheet: View {
    let package: CapturePackage
    /// The scan was deleted here, or became a new scan: the list reloads.
    var onDeleted: () -> Void = {}

    @Environment(ScanUploadCenter.self) private var center
    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            BWPage {
                content
            }
            .navigationTitle("Upload scan")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }

    private var access: ScanAccess {
        .of(package, record: package.scanId.flatMap(center.record), reader: auth.markReader,
            instance: auth.instance.map(WallCaches.partition(for:)))
    }

    @ViewBuilder
    private var content: some View {
        if !access.isUsable, let text = access.text {
            // Another person signed in while the sheet was open.
            BWNotice(text: text.text, kind: text.kind)
        } else if let scanId = package.scanId, let record = center.record(scanId) {
            ScanUploadProgressPanel(package: package, record: record) {
                onDeleted()
                dismiss()
            }
        } else if package.scanId == nil || !package.isComplete {
            BWNotice(text: "Only a finished scan with a readable manifest can be uploaded.", kind: .danger)
        } else if let client = instances.client, let scanId = package.scanId {
            ScanUploadSetup(package: package, scanId: scanId, client: client)
        } else {
            BWNotice(text: "Sign in to an instance to upload this scan.", kind: .info)
        }
    }
}
