import Foundation

/// The Wall Training pages' sentences, as the web's pages word them.
enum TrainingText {
    static let title = "Wall Training"
    static let intro = "Photos you label here help train the hold detector. They are not walls, and only you see them."
    static let newPhotoHint = "A sharp photo of a climbing wall, without people."
    static let switchedOff = "Wall Training is switched off for your account. You can still look at and delete your photos."
    static let switchedOffProject = "Wall Training is switched off for your account. You can still delete this project."
    static let noticeFirst = "Read what your photos are used for. Until then you can look at your photos and delete them."
    static let rightQuestion = "Is this a hold with the right outline?"
    static let allChecked = "Every hold is checked."
    static let noticeChanged = "The notice has changed. Read it, then choose the photo again."
    static let noticeFirstProject = "Read the notice on the Wall Training page before you change this photo."
    static let notEnabled = "Wall Training is not switched on for this account."
    static let boxDuringSave = "The box was not added: a save was under way. Draw it again."
    static let leaveQuestion = "Unsaved label changes will be discarded. Leave anyway?"
    static let blurry = "This photo looks blurred. A sharper one trains better."
    static let deleteHint = "Removes the photo and everything labelled on it at once."
    static let deleteQuestion = "Delete this project? The photo and everything labelled on it go at once."
    static let withdrawQuestion = "Withdraw for good? The photo and every version are removed now and left out of later downloads."
    static let withdrawn = "Withdrawn. The photo and its versions are gone and leave every later download."
    static let photoNotLoaded = "The photo could not be loaded. Close the editor and open it again."
    static let unreadablePhoto = "This photo could not be read. Choose another one."

    /// The instance's 409: only reading the newest labels goes on.
    static let savedMeanwhile = "The labels were saved meanwhile from another page. Load the newest labels first."

    /// Also the refusal of an added hold that is there already: the instance looks at that before the stamp, so it is the
    /// answer when a save landed, its own answer was lost, and it is sent again.
    static func isSavedMeanwhile(_ message: String) -> Bool {
        message.hasPrefix("The labels were saved meanwhile") || message.hasPrefix("These labels were saved meanwhile")
            || message.hasPrefix("A new hold has the id of a hold already labelled")
    }

    static let previewLost = "The preview did not arrive. Check the connection and try again."

    /// The instance's refusal for a hold the labels no longer have: somebody else's save took it.
    static func isHoldGone(_ message: String) -> Bool {
        message.hasPrefix("That hold is no longer there")
    }

    static func message(for error: any Error) -> String {
        switch error {
        case APIError.rejected(let message): message
        case APIError.status(404): "Wall Training is not available from the app on this instance, or the project is gone."
        case APIError.rateLimited: "Too many changes at once. Wait a moment and try again."
        default: "Wall Training could not be reached. Check the connection and try again."
        }
    }
}
