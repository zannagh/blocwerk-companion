import Foundation

/// Answers of the proposal routes as the instance sends them: a main wall with a kickboard, one unsure side piece and an
/// edge where the scan stops.
enum ScanProposalFixtures {
    static let wallId = UUID(uuidString: "0c6d9b1e-6a2f-4d0f-9d61-5f2b1c7e0a10")!
    static let scanId = UUID(uuidString: "0c6d9b1e-6a2f-4d0f-9d61-5f2b1c7e0a11")!

    static let proposal = Data("""
    {"scanId":"\(scanId.uuidString.lowercased())","jobId":"0c6d9b1e-6a2f-4d0f-9d61-5f2b1c7e0a12",
     "modelId":"0c6d9b1e-6a2f-4d0f-9d61-5f2b1c7e0a13","widthMm":3100.0,"heightMm":3000.0,"angleDeg":31,
     "facets":[
      {"id":"main","name":"Main surface","angleDeg":30.6,"yawDeg":0.0,"widthMm":3100.0,"heightMm":2600.0,
       "frontMm":[[0,400],[3100,400],[3100,3000],[0,3000]],"reason":null,"areaM2":null},
      {"id":"kick","name":"Kickboard","angleDeg":0.0,"yawDeg":0.0,"widthMm":3100.0,"heightMm":400.0,
       "frontMm":[[0,0],[3100,0],[3100,400],[0,400]],"reason":null,"areaM2":null}],
     "unsure":[
      {"id":"side","name":"not joined to the wall","angleDeg":10.0,"yawDeg":70.0,"widthMm":900.0,"heightMm":2000.0,
       "frontMm":[[3100,400],[3400,400],[3400,2400],[3100,2400]],"reason":"not joined to the wall","areaM2":1.8},
      {"id":"top","name":"few holds","angleDeg":45.0,"yawDeg":0.0,"widthMm":3100.0,"heightMm":500.0,
       "frontMm":[[0,3000],[3100,3000],[3100,3350],[0,3350]],"reason":"few holds","areaM2":1.5}],
     "edges":[
      {"facet":"main","fromMm":[0,3000],"toMm":[3100,3000],"kind":"coverageEnd","sure":false,"neighbour":null},
      {"facet":"main","fromMm":[0,400],"toMm":[3100,400],"kind":"fold","sure":true,"neighbour":"kick"}],
     "warnings":["The main wall's top was hardly filmed."]}
    """.utf8)

    /// The wall's scan list with this scan in `status`, its stage line and a placement report with a tip.
    static func scanList(status: Int, stage: String? = nil) -> Data {
        let line = stage.map { "\"\($0)\"" } ?? "null"
        return Data("""
        {"scans":[{"scanId":"\(scanId.uuidString.lowercased())","createdAt":"2026-12-16T08:00:00Z",
          "receivedAt":"2026-12-16T08:05:00Z","stage":\(line),"deviceModel":"iPhone 17 Pro","totalBytes":1048576,
          "synthetic":false,"status":\(status),
          "placement":{"method":"scan","accuracyMm":null,"grade":"reference","warnings":["size-unpinned"],
            "tips":["film-closer","film-closer","move-slowly"],"sizeVsModel":null}}],
         "mayDeleteScans":false}
        """.utf8)
    }
}
