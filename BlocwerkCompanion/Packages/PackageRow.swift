import SwiftUI

struct PackageRow: View {
    let package: CapturePackage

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
            }
            Spacer(minLength: 0)
            SharePackageButton(package: package.url)
                .buttonStyle(.bwIcon)
        }
        .padding(.vertical, -BWSpace.xs)
        .bwCard(padding: 14)
    }
}
