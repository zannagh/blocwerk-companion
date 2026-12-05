import Foundation

/// A pack written to disk for its request: the files it carries, and its size.
struct ScanPackFile: Equatable, Sendable {
    var url: URL
    var bytes: Int64
    var names: [String]
}
