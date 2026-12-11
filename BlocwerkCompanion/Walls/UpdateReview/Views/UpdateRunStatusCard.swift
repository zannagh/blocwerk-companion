import SwiftUI

/// The run when it is not waiting for its review: still working, applied, failed or discarded.
struct UpdateRunStatusCard: View {
    let apply: UpdateApplyModel

    var body: some View {
        if apply.isDiscarded {
            BWNotice(text: "The update was discarded. The panels keep their current photos and holds.", kind: .info)
        } else if let run = apply.run {
            if run.status == UpdateRunState.done {
                BWNotice(text: UpdateApplyCopy.done(run), kind: .success)
            } else if run.status == UpdateRunState.failed {
                BWNotice(text: UpdateApplyCopy.failed(run), kind: .danger)
            } else if run.status == UpdateRunState.discarded {
                BWNotice(text: "The update was discarded. The panels keep their current photos and holds.", kind: .info)
            } else {
                HStack(spacing: BWSpace.m) {
                    ProgressView()
                    Text(run.status == UpdateRunState.applying ? "Applying the update…" : "The update is being prepared…")
                        .bwFont(.body).foregroundStyle(.bwText)
                }
            }
        }
    }
}
