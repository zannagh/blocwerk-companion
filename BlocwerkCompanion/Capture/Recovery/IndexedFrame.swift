/// A frame of the journal with its line number, which names its depth files.
struct IndexedFrame: Equatable, Sendable {
    var index: Int
    var frame: FrameEntry
}
