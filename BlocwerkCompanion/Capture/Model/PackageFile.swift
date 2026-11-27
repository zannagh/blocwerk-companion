struct PackageFile: Codable, Equatable, Sendable {
    /// Path inside the package.
    var name: String
    var bytes: Int
    /// Lowercase hex.
    var sha256: String
}
