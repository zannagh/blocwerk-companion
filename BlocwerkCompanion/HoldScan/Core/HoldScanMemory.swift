/// The memory around a computation, in bytes.
struct HoldScanMemory: Codable, Equatable, Sendable {
    /// What iOS let the app use. Nil where that is not known.
    var allowed: Int64?
    /// The most the app used while computing. Nil when the app ended before the computation did.
    var peak: Int64?
}
