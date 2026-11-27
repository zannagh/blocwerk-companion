import SwiftUI

/// The end of a capture: what was recorded, export and a new start.
struct CaptureSummaryView: View {
    let result: CaptureResult
    let driver: any CaptureDriving

    var body: some View {
        VStack(spacing: 12) {
            Label(
                result.isComplete ? "Capture saved" : "Capture saved incomplete",
                systemImage: result.isComplete ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                .font(.title3.weight(.semibold))
                .foregroundStyle(result.isComplete ? .green : .orange)
            Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 6) {
                row("Covered", result.greenFraction.formatted(.percent.precision(.fractionLength(0))))
                row("Length", Duration.seconds(result.stats.duration).formatted(.time(pattern: .minuteSecond)))
                row("Segments", "\(result.stats.segmentCount)")
                row("Frames", "\(result.stats.frameCount) (\(result.stats.depthFrameCount) with depth)")
                if let faces = result.meshFaces {
                    row("Mesh", "\(faces.formatted()) triangles")
                }
                row("Size", result.stats.byteCount.formatted(.byteCount(style: .file)))
            }
            .font(.subheadline.monospacedDigit())
            HStack(spacing: 12) {
                if let package = result.package {
                    SharePackageButton(package: package, title: "Export .bwscan")
                        .buttonStyle(.borderedProminent)
                }
                Button("New capture", systemImage: "plus") { driver.perform(.newCapture) }
                    .buttonStyle(.bordered)
            }
            .controlSize(.large)
        }
    }

    private func row(_ title: String, _ value: String) -> some View {
        GridRow {
            Text(title)
                .foregroundStyle(.secondary)
            Text(value)
        }
    }
}
