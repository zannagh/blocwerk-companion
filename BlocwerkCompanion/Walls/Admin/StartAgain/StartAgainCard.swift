import SwiftUI

/// Wall Settings › Start this wall again: for a wall that has only its first scan and no boulder yet. No card where it is
/// not offered.
struct StartAgainCard: View {
    /// Another number: the wall was changed by another card, so the offer is read again.
    let reread: Int
    /// Reads the wall and its settings again.
    let onChanged: () async -> Void

    @Environment(InstanceStore.self) private var instances
    @State private var model: StartAgainModel

    init(wallId: UUID, reread: Int, onChanged: @escaping () async -> Void) {
        self.reread = reread
        self.onChanged = onChanged
        _model = State(initialValue: StartAgainModel(wallId: wallId))
    }

    var body: some View {
        // Something is always there for the read to hang on to.
        VStack(spacing: 0) {
            if model.isShown {
                BWCard(title: "Start this wall again") {
                    if let offer = model.offer {
                        content(offer)
                    }
                    if let message = model.message {
                        Text(message).bwFont(.secondary).foregroundStyle(.bwText)
                    }
                }
                .disabled(model.isBusy)
            }
        }
        .task(id: reread) { await model.load(from: service) }
        .onChange(of: model.message) { _, message in
            if let message {
                AccessibilityNotification.Announcement(message).post()
            }
        }
        .confirmationDialog(StartAgainText.ask, isPresented: isAsking, titleVisibility: .visible, presenting: model.asked) { offer in
            Button("Empty the wall", role: .destructive) {
                Task {
                    if await model.startAgain(offer, with: service) {
                        await onChanged()
                    }
                }
            }
        } message: { offer in
            Text(StartAgainText.consequence(offer))
        }
    }

    @ViewBuilder
    private func content(_ offer: StartAgainOffer) -> some View {
        Text(StartAgainText.about).bwFont(.secondary).foregroundStyle(.bwTextSecondary)
        if let stopped = offer.stopped {
            Text(stopped).bwFont(.secondary).foregroundStyle(.bwText)
        } else {
            Button("Empty this wall and start again") { Task { await model.ask(with: service) } }
                .buttonStyle(BWDangerButtonStyle())
        }
    }

    private var isAsking: Binding<Bool> {
        Binding(get: { model.asked != nil }, set: { if !$0 { model.dismiss() } })
    }

    private var service: (any StartAgainService)? {
        StartAgainServices.current(instances: instances)
    }
}
