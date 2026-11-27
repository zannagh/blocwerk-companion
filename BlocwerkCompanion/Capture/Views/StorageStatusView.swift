import SwiftUI

struct StorageStatusView: View {
    let status: StorageStatus
    let isIdle: Bool

    private var text: String {
        let time = Duration.seconds(status.remainingDuration).formatted(.time(pattern: .minuteSecond))
        let space = status.freeBytes.formatted(.byteCount(style: .file))
        return isIdle && !status.canStart
            ? "\(space) free: not enough to start a recording"
            : "About \(time) of recording left, \(space) free"
    }

    var body: some View {
        Text(text)
            .bwFont(.caption)
            .monospacedDigit()
            .foregroundStyle(.bwTextSecondary)
    }
}
