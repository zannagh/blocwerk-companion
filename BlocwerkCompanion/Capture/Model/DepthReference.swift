struct DepthReference: Codable, Equatable, Sendable {
    var file: String
    var confidence: String?
    var width: Int
    var height: Int
}
