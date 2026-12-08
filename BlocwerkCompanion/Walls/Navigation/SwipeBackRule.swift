/// When the swipe back may start: there is a page to go back to and no push or pop is running.
enum SwipeBackRule {
    static func mayBegin(pages: Int, isTransitioning: Bool) -> Bool {
        pages > 1 && !isTransitioning
    }
}
