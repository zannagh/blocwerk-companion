import Foundation

/// Why the photos were not sent; the sentence is what the reader sees. The photos stay on the iPhone in every case.
enum PanelUpdateError: Error, Equatable, LocalizedError {
    case refused(String)
    case notAvailable
    case offline
    case otherUpdate
    case alreadyUsed
    case wallChanged
    case stillSorting
    case startedOtherwise

    var errorDescription: String? {
        switch self {
        case .refused(let message): message
        case .notAvailable: "This instance does not take panel photos from the app yet. Share the files instead."
        case .offline: "The instance could not be reached. Your photos are kept here; try again when you are online."
        case .otherUpdate:
            "Another update of this wall is already open. Finish or discard it on the website, then send again."
        case .alreadyUsed:
            "The website already uses other photos for this update. Discard that update there, then send again."
        case .wallChanged: "The wall changed since you answered. Check the panels again."
        case .stillSorting: "The instance is still comparing the photos. Send them again in a moment."
        case .startedOtherwise:
            "This update already runs, but not the way you chose now. Discard it on the website, then send again."
        }
    }
}
