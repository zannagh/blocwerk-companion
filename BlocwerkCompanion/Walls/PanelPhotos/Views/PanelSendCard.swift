import SwiftUI

/// The end of the preparation: what is still missing, Send, and the photos as files.
struct PanelSendCard: View {
    let model: PanelPhotosModel
    let plan: PanelPhotoPlan
    let send: () -> Void

    @State private var asksToSend = false
    @State private var shared: [URL] = []
    @State private var isSharing = false

    var body: some View {
        BWCard(title: "Prepare the update") {
            ForEach(plan.blockers, id: \.self) { text in
                Label(text, systemImage: "exclamationmark.circle")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
            }
            if model.savedAt != nil {
                BWNotice(text: "You are offline. Your photos and answers stay on this iPhone; send them later.", kind: .info)
            }
            if let sent = model.sentCount {
                ProgressView(value: Double(sent), total: Double(max(1, model.draft.answers.count))) {
                    Text(sent < model.draft.answers.count
                        ? "Sending photo \(sent + 1) of \(model.draft.answers.count)" : "Preparing the update")
                        .bwFont(.small)
                }
            }
            Button("Send \(photoText)", systemImage: "arrow.up.circle") { asksToSend = true }
                .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
                .disabled(!plan.blockers.isEmpty || model.savedAt != nil)
            Text("Nothing changes on the wall yet. You check and confirm the update on the website.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
            if !model.draft.answers.isEmpty {
                Button("Share as files", systemImage: "square.and.arrow.up", action: share)
                    .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
            }
        }
        .confirmationDialog("Send \(photoText)?", isPresented: $asksToSend, titleVisibility: .visible) {
            Button("Send", action: send)
        } message: {
            Text(keptText)
        }
        .sheet(isPresented: $isSharing, onDismiss: PanelPhotoSharing.removeCopies) {
            ActivityView(items: shared)
        }
    }

    private var photoText: String {
        model.draft.answers.count == 1 ? "1 photo" : "\(model.draft.answers.count) photos"
    }

    private var keptText: String {
        let kept = plan.livePlaces.count { model.draft.answer(for: $0.cell) == nil }
        switch kept {
        case 0: return "Every panel gets a new photo."
        case 1: return "1 panel keeps its old photo."
        default: return "\(kept) panels keep their old photos."
        }
    }

    private func share() {
        guard let store = model.store, let wall = model.wall else {
            return
        }
        do {
            shared = try PanelPhotoSharing.files(for: model.draft, wallName: wall.name, store: store)
            isSharing = true
        } catch {
            model.failure = "The files could not be prepared."
        }
    }
}
