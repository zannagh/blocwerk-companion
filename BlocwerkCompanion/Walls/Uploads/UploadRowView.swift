import SwiftUI

/// An upload on the list: its name and a progress bar with Cancel while it goes, "Added" when it is stored, and the
/// sentence with Try again or Dismiss when it stopped.
struct UploadRowView: View {
    let job: UploadJob
    let cancel: () -> Void
    let retry: () -> Void
    let dismiss: () -> Void
    /// The instance this upload belongs to when it is not the active one: it waits until that one is active again.
    var waitingFor: String?

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            HStack(spacing: BWSpace.m) {
                Image(systemName: job.target.isVideo ? "video" : "photo")
                    .foregroundStyle(.bwTextSecondary)
                Text(job.title).bwFont(.small).fontWeight(.semibold).foregroundStyle(.bwText).lineLimit(1)
                Spacer(minLength: 0)
                Text(ByteCountFormatter.string(fromByteCount: job.byteCount, countStyle: .file))
                    .bwFont(.caption).foregroundStyle(.bwTextSecondary)
            }
            content
        }
        .padding(BWSpace.xl)
        .background(.bwBgSurfaceAlt, in: .rect(cornerRadius: BWRadius.small))
        .accessibilityElement(children: .contain)
    }

    @ViewBuilder
    private var content: some View {
        switch job.state {
        case .queued, .uploading:
            if let waitingFor {
                Text("Waiting for \(waitingFor). Switch to it to follow this upload.")
                    .bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
            HStack(spacing: BWSpace.m) {
                ProgressView(value: job.progress)
                    .tint(.bwAccent)
                    .accessibilityLabel("Uploading")
                    .accessibilityValue("\(Int(job.progress * 100)) percent")
                Text("\(Int(job.progress * 100))%").bwFont(.caption).monospacedDigit().foregroundStyle(.bwTextSecondary)
                Button("Cancel", action: cancel).bwFont(.small).foregroundStyle(.bwAccent)
            }
        case .done:
            HStack {
                Text("Added ✓").bwFont(.small).foregroundStyle(.bwSuccessText)
                Spacer()
                Button("Dismiss", action: dismiss).bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
        case .failed(let message, _):
            VStack(alignment: .leading, spacing: BWSpace.s) {
                Text(message).bwFont(.small).foregroundStyle(.bwDangerText)
                HStack(spacing: BWSpace.xl) {
                    if job.canRetry, waitingFor == nil {
                        Button("Try again", action: retry).bwFont(.small).foregroundStyle(.bwAccent)
                    }
                    Button("Dismiss", action: dismiss).bwFont(.small).foregroundStyle(.bwTextSecondary)
                }
            }
        }
    }
}
