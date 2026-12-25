import Foundation

/// The border page's sentences.
enum WallBorderText {
    static let title = "Wall border"
    static let drawn = "Drag a point. Tap the line for a new one."
    static let notDrawn = "The line around the part of the photo that is the wall. It is not drawn yet."
    static let noPhoto = "This wall has no photo to draw a border on."
    static let missing = "Your instance cannot do this yet, or you are not a member of this wall."
    static let adminsOnly = "Only the wall's admins can change the border."
    static let tooMany = "The border can have at most \(WallBorderShape.maxPoints) points."
    static let leaveQuestion = "Unsaved changes to the border will be discarded. Leave anyway?"
    static let signedOut = "This device was signed out. Sign in again to change the border."

    static func loadMessage(for error: any Error) -> String {
        switch error {
        case APIError.status(404): missing
        case APIError.rejected(let message): message
        case APIError.unauthorized: signedOut
        case is DecodingError: "The instance sent a border this app cannot read. Update the app."
        default: "The border could not be loaded. Check your connection and try again."
        }
    }

    /// Why a save did not go through; a lost answer is told as the hold editor tells it.
    static func saveMessage(for error: any Error) -> String {
        switch error {
        case APIError.status(403): adminsOnly
        case APIError.status(404): missing
        case APIError.unauthorized: signedOut
        default: HoldEditorText.message(for: error)
        }
    }
}
