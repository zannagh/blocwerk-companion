import SwiftUI

/// "Work waiting for a runner": the wall's GPU jobs; nothing while there are none.
struct RunnerJobsList: View {
    let jobs: [RunnerJob]

    var body: some View {
        if !jobs.isEmpty {
            VStack(alignment: .leading, spacing: BWSpace.s) {
                Text("Work waiting for a runner").bwFont(.button).foregroundStyle(.bwTextHeading).accessibilityAddTraits(.isHeader)
                ForEach(jobs) { job in
                    VStack(alignment: .leading, spacing: BWSpace.xxs) {
                        Text(RunnerFormat.jobLabel(job)).bwFont(.secondary).foregroundStyle(.bwText)
                        Text(RunnerFormat.jobHint(job)).bwFont(.small).foregroundStyle(.bwTextSecondary)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }
}
