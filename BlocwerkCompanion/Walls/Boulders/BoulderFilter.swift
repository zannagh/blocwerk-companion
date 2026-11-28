import Foundation

/// What the boulder list shows: the web wall view's filters that the documents can answer.
struct BoulderFilter: Hashable, Sendable {
    var search = ""
    var sort = BoulderSort.newest
    /// The easiest grade shown (V or Font), or nil.
    var gradeMin: String?
    var gradeMax: String?
    var attempted = false
    var done = false
    var notDone = false
    var favourites = false
    /// The web's filters from `boulder-meta`, offered once it was read.
    var createdByMe = false
    var hasBetaVideo = false
    var needsReview = false
    /// The browser's choice (a style, a hold type, an own list); not counted as a filter, it has its own bar.
    var scope = BoulderScope.all

    /// How many filters narrow the list (the chip's count), as the web app counts them.
    var activeCount: Int {
        [
            !search.trimmingCharacters(in: .whitespaces).isEmpty,
            gradeMin != nil || gradeMax != nil,
            attempted, done, notDone, favourites, createdByMe, hasBetaVideo, needsReview,
        ].count { $0 }
    }
}
