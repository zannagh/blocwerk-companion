import SwiftUI

/// Says nothing while recording until a limit is near; no countdown.
struct StorageStatusView: View {
    let status: StorageStatus
    let isIdle: Bool

    var body: some View {
        if isIdle && !status.canStart {
            Text("\(status.freeBytes.formatted(.byteCount(style: .file))) free: not enough to start a recording")
                .bwFont(.caption)
                .monospacedDigit()
                .foregroundStyle(.bwTextSecondary)
        } else if !isIdle, let note = status.note {
            Text(note.message)
                .bwFont(.caption)
                .foregroundStyle(.bwWarningText)
                .multilineTextAlignment(.center)
        }
    }
}
