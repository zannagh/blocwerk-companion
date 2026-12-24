import SwiftUI

/// Wall Settings › Undo the last update: what comes back and what stays behind, then one question. No card when there is
/// nothing to undo.
struct UpdateUndoCard: View {
    /// Another number: the wall was changed by another card, so the offer is read again.
    let reread: Int
    /// Reads the wall and its settings again.
    let onChanged: () async -> Void

    @Environment(InstanceStore.self) private var instances
    @State private var model: UpdateUndoModel
    @State private var asked: UpdateUndoOffer?

    init(wallId: UUID, reread: Int, onChanged: @escaping () async -> Void) {
        self.reread = reread
        self.onChanged = onChanged
        _model = State(initialValue: UpdateUndoModel(wallId: wallId))
    }

    var body: some View {
        // Something is always there for the read to hang on to.
        VStack(spacing: 0) {
            if model.isShown {
                BWCard(title: "Undo the last update") {
                    if let failure = model.failure {
                        BWNotice(text: failure, kind: .danger)
                    }
                    if let done = model.done {
                        BWNotice(text: done, kind: .success)
                    }
                    if let blocked = model.state?.blocked {
                        Text(blocked).bwFont(.secondary).foregroundStyle(.bwText)
                    }
                    if let offer = model.state?.offer {
                        UpdateUndoSummary(offer: offer)
                        Button("Undo this update") { asked = offer }
                            .buttonStyle(BWDangerButtonStyle())
                    }
                }
                .disabled(model.isBusy)
            }
        }
        .task(id: reread) { await model.load(from: service) }
        .onChange(of: model.failure ?? model.done) { _, message in
            if let message {
                AccessibilityNotification.Announcement(message).post()
            }
        }
        .confirmationDialog(UpdateUndoText.ask, isPresented: isAsking, titleVisibility: .visible, presenting: asked) { offer in
            Button("Undo the update", role: .destructive) {
                Task {
                    if await model.undo(offer, with: service) {
                        await onChanged()
                    }
                }
            }
        } message: { offer in
            Text(UpdateUndoText.consequence(offer))
        }
    }

    private var isAsking: Binding<Bool> {
        Binding(get: { asked != nil }, set: { if !$0 { asked = nil } })
    }

    private var service: (any UpdateUndoService)? {
        UpdateUndoServices.current(instances: instances)
    }
}
