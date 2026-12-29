import SwiftUI

/// A started upload: where it goes, how far it is, why it waits or stopped, and what the reader can do: pause, go on,
/// start over, switch mobile data, and once the server has the scan, delete it from this iPhone.
struct ScanUploadProgressPanel: View {
    let package: CapturePackage
    let record: ScanUploadRecord
    let onDeleted: () -> Void

    @Environment(ScanUploadCenter.self) private var center
    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @State private var asksToDelete = false
    @State private var startsOver = false
    @State private var asksToStartOver = false
    @State private var asksForNewScan = false
    @State private var failure: String?

    private var progress: ScanUploadProgress? { center.progress[record.scanId] }

    /// An upload from an older version, which did not note whose it is.
    private var asksWhose: Bool {
        client != nil && !record.status.isReceived && auth.markReader.isKnown && auth.markReader.ownership(of: record) == .unclear
    }

    private var line: ScanUploadText? {
        ScanUploadText.line(
            record: record, progress: progress, waitingForNetwork: center.waitingForNetwork.contains(record.scanId),
            isRunning: center.isRunning(record.scanId),
            needsUpdate: center.needsUpdate.contains(record.scanId))
    }

    /// The client of the upload's own instance, if that is the active one.
    private var client: APIClient? {
        instances.client.flatMap { WallCaches.partition(for: $0.baseURL) == record.instance ? $0 : nil }
    }

    var body: some View {
        Group {
            if startsOver, let client {
                ScanUploadSetup(
                    package: package, scanId: record.scanId, client: client,
                    fixedWall: WallSummary(id: record.wallId, name: record.wallName, photoSha: nil, boulderCount: nil),
                    onBack: { startsOver = false })
            } else {
                panel
            }
        }
        // The new start replaced the record: back to its progress.
        .onChange(of: record.status) { _, status in
            if status == .uploading {
                startsOver = false
            }
        }
    }

    private var panel: some View {
        VStack(alignment: .leading, spacing: BWSpace.xl) {
            Text("\(record.wallName) on \(record.instanceHost)")
                .bwFont(.itemName)
                .foregroundStyle(.bwTextHeading)
            if let progress, record.status == .uploading {
                ProgressView(value: progress.fraction)
                Text(ScanUploadText.bytes(progress))
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
            }
            if let line, !asksWhose {
                BWNotice(text: line.text, kind: line.kind)
            }
            if let failure {
                BWNotice(text: failure, kind: .danger)
            }
            if !record.status.isReceived {
                ScanUploadOption(
                    title: "Use mobile data", detail: "Off: the upload waits for Wi-Fi.",
                    isOn: Binding(
                        get: { record.allowsCellular },
                        set: { center.setAllowsCellular($0, for: record.scanId, client: client) }))
            }
            if asksWhose {
                BWNotice(
                    text: "This upload was started before the app noted who uploads a scan. If it is yours, it goes on with your account.",
                    kind: .info)
                Button("It is mine, go on") { goOn() }
                    .buttonStyle(.bwPrimary)
            } else {
                actions
            }
        }
        .confirmationDialog("Delete this scan from this device?", isPresented: $asksToDelete, titleVisibility: .visible) {
            Button("Delete from this device", role: .destructive) { delete() }
        } message: {
            Text("The server has received it and keeps its copy.")
        }
        .confirmationDialog("Start this upload over?", isPresented: $asksToStartOver, titleVisibility: .visible) {
            Button("Start over") { startsOver = true }
        } message: {
            Text("You choose the photos and mobile data again; the scan goes to \(record.wallName) again. What the server already has is not sent twice.")
        }
        .confirmationDialog("Upload as a new scan?", isPresented: $asksForNewScan, titleVisibility: .visible) {
            Button("Upload as a new scan") { uploadAsNewScan() }
        } message: {
            Text("The server keeps the scan it already has. This one goes as a separate scan, with its photos as they are now.")
        }
    }

    @ViewBuilder
    private var actions: some View {
        switch record.status {
        case .uploading:
            // Video and the mesh go on chunk by chunk while the app is in the background; the small files and the
            // finish need it open.
            if !center.needsUpdate.contains(record.scanId) {
                BWNotice(text: "Video and the mesh keep uploading in the background. Keep the app open to send the rest and finish.", kind: .info)
            }
            Button("Pause") { center.pause(record.scanId) }
                .buttonStyle(.bwSecondary)
        case .stopped:
            if client != nil {
                Button("Go on") { goOn() }
                    .buttonStyle(.bwPrimary)
            } else {
                BWNotice(text: "Switch to \(record.instanceHost) and sign in to go on.", kind: .info)
            }
            if record.serverHasOlderVersion == true {
                BWNotice(text: "The server already has this scan as it was before its photos changed.", kind: .info)
                Button("Upload as a new scan") { asksForNewScan = true }
                    .buttonStyle(.bwSecondary)
            } else if client != nil {
                Button("Start over") { asksToStartOver = true }
                    .buttonStyle(.bwSecondary)
            }
        case .received:
            Button("Delete from this device", role: .destructive) { asksToDelete = true }
                .buttonStyle(.bwDanger)
        }
    }

    private func goOn() {
        if let client {
            center.resume(record.scanId, client: client, reader: auth.markReader)
        }
    }

    /// Gives the scan a new id and takes the old upload off the list; the sheet closes and the scan can be uploaded again.
    private func uploadAsNewScan() {
        do {
            try ScanPackageIdentity.renew(package.url)
            center.forget(record.scanId)
            onDeleted()
        } catch {
            failure = "The scan could not be made a new one: \(error.localizedDescription)"
        }
    }

    private func delete() {
        do {
            try PackageStore().delete(package)
            center.forget(record.scanId)
            onDeleted()
        } catch {
            failure = "The scan could not be deleted: \(error.localizedDescription)"
        }
    }
}
