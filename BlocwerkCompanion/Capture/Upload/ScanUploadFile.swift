import Foundation

/// One file of a package as the manifest lists it, and where it lies on this iPhone.
struct ScanUploadFile: Equatable, Sendable {
    /// Larger files go through their own, slower lane (at most two at a time).
    static let largeBytes = 8 * 1024 * 1024

    var name: String
    var bytes: Int64
    var sha256: String
    var url: URL

    /// A video piece, the mesh or a large raw stream: worth a background task of its own.
    var isLarge: Bool {
        bytes >= Self.largeBytes || name.hasPrefix("video/") || name.hasPrefix("mesh/")
    }
}
