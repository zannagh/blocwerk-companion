import SwiftUI

extension View {
    /// The system's swipe back from the left edge on a page of a stack whose navigation bar is hidden. Put on the root
    /// page and on each pushed one, so it is set again whichever page shows.
    func systemSwipeBack() -> some View {
        background { SwipeBackProbe().frame(width: 0, height: 0).accessibilityHidden(true) }
    }
}
