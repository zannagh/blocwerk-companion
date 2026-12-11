import Foundation

/// The words about the wall's current panel update.
enum UpdateRunCopy {
    static func bannerTitle(_ run: UpdateRunState) -> String {
        run.waitsForReview ? "A wall update is waiting for its review" : "A wall update is being prepared"
    }

    static func bannerHint(_ run: UpdateRunState) -> String {
        run.waitsForReview
            ? "Nothing is live yet. Check what the update found, then apply it."
            : "The new photos are being matched with the wall. This takes a few minutes."
    }
}
