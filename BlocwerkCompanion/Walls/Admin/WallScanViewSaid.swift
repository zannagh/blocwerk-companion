/// What came of switching the scan view on kiosks.
enum WallScanViewSaid: Equatable {
    case saved(Bool)
    /// With the instance's reason, where it gave one.
    case notSaved(String?)
    /// The change failed and the settings could not be read again either. The reason is nil when no answer came.
    case unknown(String?)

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
        case .notSaved(nil): "Could not change this setting. Nothing was saved. Please try again."
        case .notSaved(let reason?): "\(reason) Nothing was saved."
        case .unknown(let reason):
            "\(reason ?? "No answer came.") It may or may not have been changed. Open this page again to check."
        }
    }
}
