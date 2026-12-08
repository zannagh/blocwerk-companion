import Foundation

/// The hold editor's sentences.
enum HoldEditorText {
    static let switchQuestion = "Unsaved hold changes on this panel will be discarded. Switch anyway?"
    static let leaveQuestion = "Unsaved hold changes on this panel will be discarded. Leave anyway?"

    static func saved(retired: [RetiredBoulder]) -> String {
        guard !retired.isEmpty else {
            return "Hold changes saved."
        }
        let names = retired.map(\.name).joined(separator: ", ")
        let who = retired.count == 1 ? "1 boulder lost a hold and is" : "\(retired.count) boulders lost a hold and are"
        return "Hold changes saved. \(who) historic now: \(names)."
    }

    static let selectionGone = "The hold you picked is no longer on this panel: it was removed or merged meanwhile."

    /// After a 409: the holds someone changed meanwhile show their new state.
    static func stale(_ count: Int) -> String {
        let holds = count == 1 ? "1 hold was" : "\(count) holds were"
        return "\(holds) changed by someone else meanwhile: \(count == 1 ? "it shows its" : "they show their") state now and your "
            + "changes to \(count == 1 ? "it" : "them") were not saved. Your other changes are saved or wait to be saved."
    }

    static func saveLabel(_ count: Int) -> String {
        count == 1 ? "Save 1 change" : "Save \(count) changes"
    }

    static func message(for error: any Error) -> String {
        switch error {
        case APIError.rejected(let message): message
        case APIError.status(403): "You may not edit the holds of this wall."
        // The instance says why when a hold or panel is gone; a bare 404 is a wall this account cannot edit, or an
        // instance without the hold editor for the app.
        case APIError.status(404): "This panel's holds cannot be edited from the app: it is not on a wall you edit, or the instance is too old for it."
        case APIError.unauthorized: "This device was signed out. Sign in again to edit holds."
        default: "Not saved: the instance could not be reached. Try again; nothing is saved twice."
        }
    }
}
