import SwiftUI

/// A started upload: where it goes, how far it is, why it waits or stopped, and what the reader can do: pause, go on,
/// start over, switch mobile data, and once the server has the scan, delete it from this iPhone.
struct ScanUploadProgressPanel: View {
    let package: CapturePackage
    let record: ScanUploadRecord
    let onDeleted: () -> Void

    @Environment(ScanUploadCenter.self) private var center
    @Environment(InstanceStore.self) private var instances
    @State private var asksToDelete = false
    @State private var startsOver = false
    @State private var failure: String?

    private var progress: ScanUploadProgress? { center.progress[record.scanId] }

    private var line: ScanUploadText? {
        ScanUploadText.line(
            record: record, progress: progress, waitingForNetwork: center.waitingForNetwork.contains(record.scanId),
            isRunning: center.isRunning(record.scanId))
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
                    fixedWall: WallSummary(id: record.wallId, name: record.wallName, photoSha: nil, boulderCount: nil))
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
            if let line {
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
            actions
        }
        .confirmationDialog("Delete this scan from this device?", isPresented: $asksToDelete, titleVisibility: .visible) {
            Button("Delete from this device", role: .destructive) { delete() }
        } message: {
            Text("The server has received it and keeps its copy.")
        }
    }

    @ViewBuilder
    private var actions: some View {
        switch record.status {
        case .uploading:
            Button("Pause") { center.pause(record.scanId) }
                .buttonStyle(.bwSecondary)
        case .stopped:
            if let client {
                Button("Go on") { center.resume(record.scanId, client: client) }
                    .buttonStyle(.bwPrimary)
            } else {
                BWNotice(text: "Switch to \(record.instanceHost) and sign in to go on.", kind: .info)
            }
            if client != nil {
                Button("Start over") { startsOver = true }
                    .buttonStyle(.bwSecondary)
            }
        case .received:
            Button("Delete from this device", role: .destructive) { asksToDelete = true }
                .buttonStyle(.bwDanger)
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
