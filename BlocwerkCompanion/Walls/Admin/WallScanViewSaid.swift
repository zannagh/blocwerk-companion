/// What came of switching the scan view on kiosks.
enum WallScanViewSaid: Equatable {
    case saved(Bool)
    case notSaved
    /// No answer, and the settings could not be read again either.
    case unknown

    var isSaved: Bool {
        if case .saved = self {
            return true
        }
        return false
    }

    var words: String {
        switch self {
        case .saved(true): "Saved: on. The tablet shows the scan view after its next page load."
        case .saved(false): "Saved: off. The tablet stops showing the scan view after its next page load; reload it to stop it now."
        case .notSaved: "Could not change this setting. Nothing was saved. Please try again."
        case .unknown: "No answer came, so it may or may not have been changed. Open this page again to check."
        }
    }
}
