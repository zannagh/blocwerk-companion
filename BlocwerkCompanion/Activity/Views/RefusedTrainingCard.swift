import SwiftUI

/// A session the instance refused: which one, why, and the two ways out.
struct RefusedTrainingCard: View {
    let draft: StoredTrainingDraft
    @Environment(\.activityService) private var service
    @Environment(AuthStore.self) private var auth
    @State private var isBusy = false
    @State private var asksDiscard = false
    @State private var error: String?

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            BWNotice(text: RefusedTraining(draft: draft).sentence, kind: .warning)
            if let error {
                Text(error).bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
            // With large letters they go below each other: side by side their words would break.
            FlowRow(spacing: BWSpace.m) {
                // The instance never takes back a session that was deleted.
                if draft.gone != true {
                    Button(isBusy ? "Sending…" : "Try again", action: sendAgain).buttonStyle(BWSecondaryButtonStyle())
                }
                Button("Discard") { asksDiscard = true }
                    .buttonStyle(BWDangerButtonStyle())
                    .confirmationDialog("Throw this session away?", isPresented: $asksDiscard, titleVisibility: .visible) {
                        Button("Discard", role: .destructive, action: discard)
                    }
            }
            .disabled(isBusy || service == nil)
        }
        .accessibilityElement(children: .contain)
    }

    private func sendAgain() {
        run { service in
            if let failure = await RefusedTraining(draft: draft).sendAgain(using: service) {
                error = TrainingSaveError.message(for: failure)
            } else {
                NotificationCenter.default.post(name: .activityEdited, object: nil)
            }
        }
    }

    private func discard() {
        run { await RefusedTraining(draft: draft).discard(using: $0, reader: auth.markReader) }
    }

    private func run(_ act: @escaping @MainActor (any ActivityService) async -> Void) {
        guard let service, !isBusy else {
            return
        }
        isBusy = true
        error = nil
        Task {
            await act(service)
            isBusy = false
        }
    }
}
