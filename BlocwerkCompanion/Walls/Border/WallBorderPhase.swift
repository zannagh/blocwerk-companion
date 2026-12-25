/// How far the border page is.
enum WallBorderPhase: Equatable {
    case loading
    /// There is nothing to draw on, or it could not be read: the words say which.
    case unavailable(String)
    case ready
}
