import Foundation

/// The card's sentences, as the web's card words them.
extension TrainingWall {
    var statusText: String {
        if !on {
            return canSwitchOn
                ? "Off. No training photos are made from this wall."
                : "Off. Wall Training is not switched on for your account."
        }
        if textChanged {
            return "On, but the text has changed. Photos are made again once you have agreed to the new one."
        }
        if !canSwitchOn {
            return "On, but Wall Training is not switched on for your account any more. You can switch this off."
        }
        let day = since.map { " since \($0.formatted(date: .long, time: .omitted))" } ?? ""
        return "On\(day). Switching it on sent nothing. After you finish a wall update, we offer to make training photos."
    }

    var takenBackText: String {
        let taken = switch photos {
        case 0: "No training photo was made from this wall yet."
        case 1: "The training photo made from this wall is taken back: it is deleted here and left out of later downloads."
        default: "The \(photos) training photos made from this wall are taken back: they are deleted here and left out of later downloads."
        }
        return "We stop offering it after updates. \(taken) Backups keep the photos until they expire, and copies downloaded "
            + "before stay. Of a photo you confirmed a short fingerprint stays, to recognise similar photos; the photo cannot be "
            + "made from it. A detector that was already trained keeps what it learned."
    }
}
