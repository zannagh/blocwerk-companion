/// Why a shape is not on screen.
enum ProductModelLoadError: Error, Equatable {
    /// The instance has none there any more.
    case gone
    /// Not what the instance said it is, or not a file it writes.
    case damaged
    /// The instance cannot be reached and this iPhone never opened it.
    case notSaved
    case failed
}
