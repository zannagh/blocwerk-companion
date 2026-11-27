import SwiftUI

struct PackageRow: View {
    let package: CapturePackage

    private var summary: String {
        let size = package.byteCount.formatted(.byteCount(style: .file))
        guard let count = package.frameCount else {
            return "\(size), no readable manifest"
        }
        guard package.isComplete else {
            return "\(size), unfinished recording"
        }
        return "\(count) frames, \(size)"
    }

    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                if let startedAt = package.startedAt {
                    Text(startedAt, format: .dateTime)
                } else {
                    Text(package.name)
                        .font(.caption.monospaced())
                }
                Text(summary)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            SharePackageButton(package: package.url)
                .labelStyle(.iconOnly)
                .buttonStyle(.borderless)
        }
    }
}
