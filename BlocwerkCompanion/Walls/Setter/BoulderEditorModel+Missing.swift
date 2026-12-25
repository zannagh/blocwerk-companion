import Foundation

/// The web's line under Save as Draft and Publish while one of them is grey. A draft needs a name only.
extension BoulderEditorModel {
    /// What a new boulder still needs; nil when both buttons work, and for a revise.
    var missing: String? {
        guard !isRevise else {
            return nil
        }
        return switch (canSaveDraft, picks.isEmpty) {
        case (false, true): "Give it a name to save it, and choose at least one hold to publish it."
        case (false, false): "Give it a name."
        case (true, true): "Choose at least one hold to publish it."
        case (true, false): nil
        }
    }
}
