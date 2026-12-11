import Foundation

/// The link tool's sentences, as the web's tool and reminder word them.
enum PanelLinkText {
    static let title = "Link holds across panels"
    static let intro = "Where two panels overlap, a hold appears once on each photo. Tap it on both, then link them so "
        + "boulders and edits treat them as one physical hold."
    static let finalizedNote = "Links finalized for this generation — the wall page no longer asks about linking."
    static let showReminder = "Show the reminder again"
    static let needsTwoPanels = "This tool needs at least two live panels. Add another panel to the wall first."
    static let legend = "Outline: blue, thin — not linked; green with a number — linked (the number counts its links to "
        + "the other photo, ↗ means its link goes to another photo); red, dashed, with 2 or more — linked to more than one "
        + "hold on the other photo. A hold is the same as only one hold there, so break the wrong link."
    static let finalized = "Links finalized — the reminder returns after the next wall update"
    static let reminderBack = "Link reminder switched back on"
    static let breakQuestion = "Break this link? The two holds are no longer the same physical hold."

    static func linkedThisSession(_ count: Int) -> String {
        "\(count) hold\(count == 1 ? "" : "s") linked this session."
    }

    static func existing(_ count: Int) -> String {
        "\(count) existing link\(count == 1 ? "" : "s") between these two panels" + (count == 0 ? "." : ":")
    }

    static func panelName(_ panel: WallPanel) -> String {
        "Panel \(panel.col + 1)·\(panel.row + 1)"
    }

    static func message(for error: any Error) -> String {
        switch error {
        case APIError.rejected(let message): message
        case APIError.status(403): "You may not link the holds of this wall."
        // An instance from before the app's link routes answers a bare 404, and 405 for Link (only the read is there).
        case APIError.status(404), APIError.status(405):
            "Holds cannot be linked from the app here: the wall is not one you edit, or the instance is too old for it."
        case APIError.rateLimited: "Too many changes at once. Wait a moment and try again."
        default: "The links could not be changed. Check the connection and try again."
        }
    }
}
