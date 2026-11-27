struct VideoInfo: Codable, Equatable, Sendable {
    var file: String
    var codec: String
    var width: Int
    var height: Int
}
