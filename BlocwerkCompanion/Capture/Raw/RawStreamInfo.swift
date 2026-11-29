/// Describes one raw stream in the manifest, for whoever reads the package later.
struct RawStreamInfo: Codable, Equatable, Sendable {
    var file: String
    var content: String
    var rate: String
}
