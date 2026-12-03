import SwiftUI

/// One panel of the list: its old photo, its new one, and what can be done about it.
struct PanelPhotoRow: View {
    let model: PanelPhotosModel
    let place: PanelPlace
    let ask: () -> Void

    @State private var asksToDelete = false

    var body: some View {
        HStack(alignment: .center, spacing: BWSpace.xl) {
            picture("Old") { PanelReferenceImage(wallId: model.wallId, place: place) }
            picture("New") {
                if let answer {
                    PanelNewPhoto(url: model.store?.url(answer.file), longSide: 400)
                } else {
                    RoundedRectangle(cornerRadius: BWRadius.small)
                        .strokeBorder(.bwBorder, style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                }
            }
            VStack(alignment: .leading, spacing: BWSpace.xs) {
                Text(place.cell.name).bwFont(.itemName).foregroundStyle(.bwTextHeading)
                Text(status).bwFont(.small).foregroundStyle(statusColor)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            menu
        }
        .confirmationDialog(
            "Delete the new photo of the \(place.cell.nameInSentence)?", isPresented: $asksToDelete, titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) { model.removePhoto(place.cell) }
        }
    }

    private var answer: PanelPhotoAnswer? { model.draft.answer(for: place.cell) }
    private var isKept: Bool { model.draft.kept.contains(place.cell) }
    private var isOutdated: Bool { model.plan?.isOutdated(place.cell) ?? false }

    private func picture(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(spacing: BWSpace.xxs) {
            content().frame(width: 64, height: 64)
            Text(title).bwFont(.caption).foregroundStyle(.bwTextSecondary)
        }
        .accessibilityHidden(true)
    }

    private var status: String {
        if isOutdated {
            return "Wall changed, check again"
        }
        if answer != nil {
            return place.isLive ? "New photo" : "New panel"
        }
        return isKept ? "Keeps the old photo" : "No new photo yet"
    }

    private var statusColor: Color {
        if isOutdated {
            return .bwWarningText
        }
        return answer == nil ? .bwTextSecondary : .bwSuccessText
    }

    private var menu: some View {
        Menu {
            if answer != nil {
                Button("Change panel", systemImage: "arrow.left.arrow.right") {
                    model.changePanel(place.cell)
                    ask()
                }
                Button("Delete the new photo", systemImage: "trash", role: .destructive) { asksToDelete = true }
            } else {
                Button(isKept ? "Plan a new photo" : "Keep the old photo") { model.setKept(place.cell, !isKept) }
            }
        } label: {
            Image(systemName: "ellipsis.circle")
                .foregroundStyle(.bwAccent)
                .frame(width: 44, height: 44)
        }
        .accessibilityLabel("Options for \(place.cell.nameInSentence)")
    }
}
