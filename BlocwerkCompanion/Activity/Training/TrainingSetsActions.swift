import SwiftUI

/// Under the sets of a training screen: whether they are saved, then Finish and Discard.
struct TrainingSetsActions<Draft: SessionDraft>: View {
    let sync: TrainingSync<Draft>
    let progress: TrainingProgress
    let sets: Int
    let finishLabel: String
    let isSaving: Bool
    let onFinish: () -> Void
    let onDiscard: () -> Void

    @State private var asksDiscard = false

    var body: some View {
        VStack(spacing: BWSpace.m) {
            if let state {
                Text(state).bwFont(.secondary).foregroundStyle(.bwTextSecondary).multilineTextAlignment(.center)
            }
            Button(isSaving ? "Saving..." : finishLabel, action: onFinish)
                .buttonStyle(TrainingButtonStyle(fill: .bwSecondaryTint, size: 17.6, padding: 16))
                .disabled(isSaving)
            Button("Discard") { asksDiscard = true }
                .buttonStyle(BWDangerButtonStyle(fullWidth: true))
                .disabled(isSaving)
                .confirmationDialog(question, isPresented: $asksDiscard, titleVisibility: .visible) {
                    Button("Discard", role: .destructive, action: onDiscard)
                }
        }
    }

    private var isSaved: Bool {
        sync.isSaved(progress)
    }

    /// Nil on an instance that takes a session only as a whole: nothing is saved there before Finish.
    private var state: String? {
        if !sync.isSending, let refusal = sync.refusal(of: progress) {
            "Not accepted. \(refusal.reason) Kept on this iPhone.\(refusal.isGone ? " The next set starts a new session." : "")"
        } else if sync.savesWhole {
            nil
        } else if isSaved {
            "Saved. Discard removes \(sets == 1 ? "it" : "them")."
        } else if sync.isSending {
            "Saving…"
        } else {
            "Not saved yet. The next set or Finish sends \(sets == 1 ? "it" : "them") again."
        }
    }

    private var question: String {
        "\(isSaved ? "Delete" : "Throw away") \(sets) \(isSaved ? "saved " : "")set\(sets == 1 ? "" : "s")?"
    }
}
