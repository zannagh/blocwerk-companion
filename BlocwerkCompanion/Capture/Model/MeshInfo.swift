/// The ARKit mesh saved at the end of the recording.
struct MeshInfo: Codable, Equatable, Sendable {
    var file: String
    var format = "ply-binary-le"
    var vertexCount: Int
    var faceCount: Int
    /// The world origin the vertices refer to (see `CaptureSegment.worldFrame`).
    var worldFrame: Int
}
