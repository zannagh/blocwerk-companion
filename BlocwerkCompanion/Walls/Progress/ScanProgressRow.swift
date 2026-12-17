import SwiftUI

struct ScanProgressRow: View {
    let scan: JobProgressItem

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.xs) {
            Text("Processing the scan").bwFont(.secondary).foregroundStyle(.bwText)
            if let percent = scan.percent {
                ProgressView(value: min(100, max(0, percent)), total: 100)
            } else {
                ProgressView()
            }
            Text(caption).bwFont(.small).foregroundStyle(.bwTextSecondary)
        }
    }

    private var caption: String {
        let first = scan.state == "queued" ? "Waiting for a scan computer" : scan.detail
        return [first, OnboardingProgress.remaining(scan.etaSeconds)].compactMap { $0 }.joined(separator: " · ")
    }
}
