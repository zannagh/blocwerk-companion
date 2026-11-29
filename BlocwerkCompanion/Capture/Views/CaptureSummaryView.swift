import SwiftUI

/// The end of a capture: what was recorded, export and a new start.
struct CaptureSummaryView: View {
    let result: CaptureResult
    let driver: any CaptureDriving

    var body: some View {
        VStack(spacing: BWSpace.xl) {
            Label(
                result.isComplete ? "Capture saved" : "Capture saved incomplete",
                systemImage: result.isComplete ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                .bwFont(.sectionTitle)
                .foregroundStyle(result.isComplete ? Color.bwSuccessText : .bwWarningText)
            Grid(alignment: .leading, horizontalSpacing: BWSpace.xxl, verticalSpacing: BWSpace.s) {
                row("Covered", result.greenFraction.formatted(.percent.precision(.fractionLength(0))))
                row("Length", Duration.seconds(result.stats.duration).formatted(.time(pattern: .minuteSecond)))
                row("Segments", "\(result.stats.segmentCount)")
                row("Frames", "\(result.stats.frameCount) (\(result.stats.depthFrameCount) with depth)")
                if let faces = result.meshFaces {
                    row("Mesh", "\(faces.formatted()) triangles")
                }
                row("Size", result.stats.byteCount.formatted(.byteCount(style: .file)))
            }
            .bwFont(.secondary)
            .monospacedDigit()
            // Stacked at full width, so neither label wraps.
            VStack(spacing: BWSpace.m) {
                if let package = result.package {
                    SharePackageButton(
                        package: package, title: "Export .bwscan",
                        opensImmediately: driver.isMock && MockScanOptions.from().openExport)
                        .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
                    Text("Export makes a second copy and takes at most 4 GB. \(ArchiveError.usbCopy)")
                        .bwFont(.caption)
                        .foregroundStyle(.bwTextSecondary)
                        .multilineTextAlignment(.center)
                }
                Button("New capture", systemImage: "plus") { driver.perform(.newCapture) }
                    .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
            }
        }
    }

    private func row(_ title: String, _ value: String) -> some View {
        GridRow {
            Text(title)
                .foregroundStyle(.bwTextSecondary)
            Text(value)
                .foregroundStyle(.bwText)
        }
    }
}
