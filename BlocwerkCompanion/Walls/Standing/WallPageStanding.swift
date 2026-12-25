import Foundation

/// Where a wall's first photo and its newest 3D scan stand (`/api/v1/walls/{w}/standing`).
struct WallPageStanding: Decodable, Equatable, Sendable {
    var photo: PhotoStanding?
    var scan: ScanStanding?

    var isEmpty: Bool {
        photo == nil && scan == nil
    }

    /// The lines the wall page does not already say elsewhere: an admin's progress card and the update banner.
    func shown(isAdmin: Bool, showsFailedUpdate: Bool) -> WallPageStanding {
        var shown = self
        if let scan, scan.reviewWaits
            || (scan.openUpdate && showsFailedUpdate)
            || (isAdmin && (scan.step == "Queued" || scan.step == "Processing")) {
            shown.scan = nil
        }
        if let photo, isAdmin, photo.busy, !photo.canRetry {
            shown.photo = nil
        }
        return shown
    }

    /// Whether the wall has something new since `before`: a line went away, or the found holds now wait for their check.
    func hasNews(since before: WallPageStanding?) -> Bool {
        guard let before else {
            return false
        }
        let isGone = (before.photo != nil && photo == nil) || (before.scan != nil && scan == nil)
        return isGone || (scan?.step == "ReviewWaits" && before.scan?.step != "ReviewWaits")
    }
}
