import SwiftUI

/// The revise page's notes, in the web's words: guessed picks to confirm, a split hold, holds gone from the wall.
/// Without a lineage read it is the documents' one note.
struct RevisePrefillNotices: View {
    let model: BoulderEditorModel

    var body: some View {
        if model.guessed.count > 0 {
            let one = model.guessed.count == 1
            BWNotice(text: "\(model.guessed.count) pre-selected \(one ? "hold is" : "holds are") only a guess (no record "
                + "of where the hold went, or it changed at the last wall update), outlined in amber dashes. "
                + "Tap \(one ? "it" : "each") to confirm or remove it.")
        }
        if model.splitCount > 0 {
            BWNotice(text: "A hold of this boulder was split — check both parts.")
        }
        if let unmapped = model.unmappedCount {
            if unmapped > 0 {
                let one = unmapped == 1
                BWNotice(
                    text: "\(unmapped) of the boulder's holds \(one ? "no longer exists" : "no longer exist") on the wall "
                        + "and \(one ? "is" : "are") not selected.",
                    kind: .info)
            }
        } else if model.missingHolds > 0 {
            BWNotice(text: "Some holds from the original boulder may no longer exist on the wall.")
        }
    }
}
