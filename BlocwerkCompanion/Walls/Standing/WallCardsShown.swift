/// What the other cards of the wall's page show right now, so a standing line that says the same stays away. Each card
/// tells it itself: a card that could not read, or has no such job, hides nothing.
struct WallCardsShown: Equatable, Sendable {
    /// The progress card's rows: photos searched or outlined, and the scan being processed.
    var photoProgress = false
    var scanProgress = false
    /// The update banner: an update being prepared, one waiting for its review, or a failed one.
    var updateWorks = false
    var updateWaits = false
    var updateFailed = false

    mutating func tell(_ progress: OnboardingProgress?) {
        photoProgress = progress?.holdDetection != nil || progress?.holdOutline != nil
        scanProgress = progress?.scan != nil
    }

    mutating func tell(_ run: UpdateRunState?) {
        updateWorks = run?.isWorking == true
        updateWaits = run?.waitsForReview == true
        updateFailed = run?.hasFailed == true
    }
}
