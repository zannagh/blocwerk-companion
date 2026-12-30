import Foundation

/// Where a wall's first photo and its newest 3D scan stand (`/api/v1/walls/{w}/standing`).
struct WallPageStanding: Decodable, Equatable, Sendable {
    var photo: PhotoStanding?
    var scan: ScanStanding?

    var isEmpty: Bool {
        photo == nil && scan == nil
    }

    /// The lines the wall page's other cards do not say already.
    func shown(beside cards: WallCardsShown) -> WallPageStanding {
        var shown = self
        if let scan, isSaid(scan, by: cards) {
            shown.scan = nil
        }
        if let photo, photo.busy, !photo.canRetry, cards.photoProgress {
            shown.photo = nil
        }
        return shown
    }

    /// Whether the live view of the hold search shows. The photo's own line counts while there is one: a failed search
    /// has its retry there. There is none once the holds are stored, or before the standing was read.
    static func showsSearch(photo: PhotoStanding?, isDirected: Bool, isWatched: Bool) -> Bool {
        photo?.busy ?? (isDirected || isWatched)
    }

    private func isSaid(_ scan: ScanStanding, by cards: WallCardsShown) -> Bool {
        if scan.reviewWaits {
            return cards.updateWaits
        }
        if scan.openUpdate {
            return cards.updateFailed
        }
        switch scan.step {
        case "Queued", "Processing": return cards.scanProgress
        case "Importing": return cards.updateWorks
        default: return false
        }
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
