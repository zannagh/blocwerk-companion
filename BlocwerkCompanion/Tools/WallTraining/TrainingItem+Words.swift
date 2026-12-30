import Foundation

/// The web list's words for a photo's stage, note and reason.
extension TrainingItem {
    /// The state where the instance says no stage, or one this app does not know.
    var stageText: String {
        switch stage {
        case "NotFinished": "Not finished"
        case "Waiting": "Waiting for an administrator"
        case "Approved": "Approved for training"
        case "Used": "Used for training"
        case "NotUsed": "Not used"
        case "TakenBack": "Withdrawn"
        default: state
        }
    }

    var noteText: String? {
        switch note {
        case "ChangesNotSent": "Opened again: the changes since are not sent."
        case "NewerWaits": "A newer version waits for an administrator."
        case "NewerNotTaken": "The newer version was not taken; the earlier one stays."
        case "LeftOutNow": "Later downloads leave it out."
        case "LeftOutNowNewerWaits": "Later downloads leave it out. A newer version waits for an administrator."
        default: nil
        }
    }

    var reasonText: String? {
        TrainingReason.text(reason)
    }
}
