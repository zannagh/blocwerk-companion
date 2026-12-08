import Foundation

/// The web crop tool's sentences (`PanelCropTool`).
enum PanelCropText {
    static let hint = "Drag the edges or the box. Holds stay where they are on the wall."

    static let undoHint = "The original photo comes back, and if nothing on this panel was edited since the crop, the "
        + "removed holds and their boulders come back too. If it was edited, only the photo is restored and the removed "
        + "holds stay deleted."

    static func plural(_ count: Int, _ noun: String) -> String {
        "\(count) \(noun)\(count == 1 ? "" : "s")"
    }

    static func percent(_ fraction: Double) -> String {
        "\(Int((fraction * 100).rounded())) %"
    }

    static func status(_ rect: PanelCropRect, cut: Int) -> String {
        "Keeps \(percent(rect.width)) × \(percent(rect.height)) of the photo" + (cut > 0 ? " · \(plural(cut, "hold")) would be removed" : "")
    }

    static func confirmQuestion(_ preview: PanelCropPreview) -> String {
        "Are you sure? This crop removes \(plural(preview.removedHoldIds.count, "hold")) that would no longer be on the photo."
    }

    static func confirmBoulders(_ preview: PanelCropPreview) -> String {
        preview.boulders.isEmpty ? "No boulder uses them." : "These boulders use them and become historic, as when a hold is deleted:"
    }

    static func undoQuestion(_ state: PanelCropState) -> String {
        "Undo this crop? It removed \(plural(state.removedHoldCount, "hold"))."
    }

    static func cropped(_ result: PanelCropResult) -> String {
        result.preview.removedHoldIds.isEmpty
            ? "Panel photo cropped; holds stay where they are on the wall"
            : "Panel photo cropped; \(plural(result.preview.removedHoldIds.count, "hold")) removed"
    }

    static func undone(_ result: PanelCropResult) -> String {
        if result.revertedFromJournal {
            return "Crop undone: original photo, removed holds and their boulders restored"
        }
        if result.holdsNotRestored > 0 {
            return "Crop undone (photo only): the panel was edited since, so \(plural(result.holdsNotRestored, "removed hold")) stay deleted"
        }
        return "Crop undone: original photo restored"
    }
}
