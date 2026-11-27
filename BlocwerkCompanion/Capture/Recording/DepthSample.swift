struct DepthSample: Sendable {
    var depth: PlaneData
    var confidence: PlaneData?
}
