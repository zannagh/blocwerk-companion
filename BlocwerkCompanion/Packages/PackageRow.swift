import SwiftUI

struct PackageRow: View {
    let package: CapturePackage
    /// The scan was deleted from this iPhone in the upload sheet.
    var onDeleted: () -> Void = {}

    @Environment(ScanUploadCenter.self) private var uploads
    @Environment(AuthStore.self) private var auth
    @State private var showsUpload = false

    private var access: ScanAccess {
        .of(package, record: package.scanId.flatMap(uploads.record), reader: auth.markReader,
            instance: auth.instance.map(WallCaches.partition(for:)))
    }

    private var upload: ScanUploadText? {
        if let text = access.text {
            return text
        }
        guard let scanId = package.scanId else {
            return nil
        }
        return ScanUploadText.line(
            record: uploads.record(scanId), progress: uploads.progress[scanId],
            waitingForNetwork: uploads.waitingForNetwork.contains(scanId), isRunning: uploads.isRunning(scanId),
            needsUpdate: uploads.needsUpdate.contains(scanId))
    }

    private var summary: String {
        let size = package.byteCount.formatted(.byteCount(style: .file))
        guard let count = package.frameCount, package.isComplete else {
            return size
        }
        return "\(count) frames, \(size)"
    }

    private var problem: String? {
        if package.frameCount == nil {
            return "No readable manifest"
        }
        return package.isComplete ? nil : "Unfinished recording"
    }

    private var recovered: String? {
        guard let recovery = package.recovery, package.isComplete else {
            return nil
        }
        let frames = "\(package.frameCount ?? 0) frames"
        return "Recovered scan: " + (recovery.meshMissing ? "\(frames), mesh missing" : frames)
    }

    var body: some View {
        HStack(spacing: BWSpace.xl) {
            VStack(alignment: .leading, spacing: BWSpace.xs) {
                Group {
                    if let startedAt = package.startedAt {
                        Text(startedAt, format: .dateTime)
                    } else {
                        Text(package.name)
                    }
                }
                .bwFont(.itemName)
                .foregroundStyle(.bwTextHeading)
                .lineLimit(2)
                Text(summary)
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
                if let problem {
                    BWChip(text: problem, kind: .warning)
                }
                if let recovered {
                    BWChip(text: recovered, kind: .info)
                }
                if let upload {
                    BWChip(text: upload.text, kind: upload.kind)
                }
            }
            Spacer(minLength: 0)
            Button {
                showsUpload = true
            } label: {
                Label("Upload", systemImage: "icloud.and.arrow.up")
            }
            .buttonStyle(.bwIcon)
            .disabled(!package.isComplete || !access.isUsable)
            SharePackageButton(package: package.url)
                .buttonStyle(.bwIcon)
                .disabled(!access.isUsable)
        }
        .onAppear {
            if DebugLaunch.scanSample == "sheet", package.name == "sample-old" {
                showsUpload = true
            }
        }
        .sheet(isPresented: $showsUpload) {
            ScanUploadSheet(package: package, onDeleted: onDeleted)
        }
        .padding(.vertical, -BWSpace.xs)
        .bwCard(padding: 14)
    }
}
