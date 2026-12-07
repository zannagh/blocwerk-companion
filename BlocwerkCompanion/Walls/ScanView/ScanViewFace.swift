import Foundation

/// A wall face as the photo sees it: its outline in photo pixels and how well the camera fits it there.
struct ScanViewFace: Decodable, Hashable, Sendable {
    let id: String
    let errorPx: Double?
    let outline: [[Double]]

    /// The 3D magnifier may show on this face: the fit is off by 5 photo pixels or less (the server's `Lens`).
    var lens: Bool {
        errorPx.map { $0 >= 0 && $0 <= 5 } ?? false
    }
}
