import Foundation

/// The words about the wall's current panel update.
enum UpdateRunCopy {
    static func bannerTitle(_ run: UpdateRunState) -> String {
        run.waitsForReview ? "A wall update is waiting for its review" : "A wall update is being prepared"
    }

    static let failedTitle = "The wall update failed"

    /// The instance's reason, which it writes for people, and that nothing happened to the wall.
    static func failedText(_ error: String?) -> String {
        let reason = (error ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard let last = reason.last else {
            return "The instance did not say why. The wall is unchanged."
        }
        return reason + (".!?".contains(last) ? "" : ".") + " The wall is unchanged."
    }

    static func bannerHint(_ run: UpdateRunState) -> String {
        run.waitsForReview
            ? "Nothing is live yet. Check what the update found, then apply it."
            : "The new photos are being matched with the wall. This takes a few minutes."
    }

    static func archivedTitle(_ count: Int) -> String {
        count == 1 ? "1 boulder went to the archive" : "\(count) boulders went to the archive"
    }

    static let archivedHint = "A hold of theirs is gone with the last update. Review each one and pick another hold to bring it back, "
        + "or leave it in the archive."
}
