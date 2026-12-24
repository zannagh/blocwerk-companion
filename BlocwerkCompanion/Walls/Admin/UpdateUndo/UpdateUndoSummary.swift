import SwiftUI

/// What an undo does: the photos and holds that come back, and by name what stays behind.
struct UpdateUndoSummary: View {
    let offer: UpdateUndoOffer

    var body: some View {
        line(UpdateUndoText.about(offer))
        line(UpdateUndoText.stays)
        ForEach(UpdateUndoText.lists(offer), id: \.title) { list in
            UpdateUndoNames(title: list.title, names: list.names)
        }
        if let links = UpdateUndoText.links(offer) {
            line(links)
        }
        if let model = UpdateUndoText.model(offer) {
            line(model)
        }
    }

    private func line(_ text: String) -> some View {
        Text(text).bwFont(.secondary).foregroundStyle(.bwTextSecondary)
    }
}
