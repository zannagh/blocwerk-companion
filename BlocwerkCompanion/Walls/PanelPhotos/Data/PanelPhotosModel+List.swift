import Foundation

/// What the list does to one panel.
extension PanelPhotosModel {
    func removePhoto(_ cell: PanelCell) {
        guard let answer = draft.answer(for: cell), change({ $0.answers.removeAll { $0.cell == cell } }) else {
            return
        }
        store?.remove(answer.file)
    }

    /// The panel keeps its old photo in this update, or not any more.
    func setKept(_ cell: PanelCell, _ kept: Bool) {
        change { draft in
            if kept {
                draft.kept.insert(cell)
            } else {
                draft.kept.remove(cell)
            }
        }
    }
}
