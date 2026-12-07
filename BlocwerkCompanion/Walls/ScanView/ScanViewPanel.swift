import Foundation

/// One panel's scan zoom (the server's `ScanViewPanel`). Tile `col_row` of level L covers `tile / L` pixels of the
/// photo the zoom was made for, from `(col, row) * tile / L`; a level lacks the tiles where the scan has no data.
struct ScanViewPanel: Decodable, Hashable, Sendable {
    let panelId: UUID
    /// The photo the tiles were made for: the shown one, or the original a cropped panel photo was cut from.
    let photoSha: String
    let width: Int
    let height: Int
    let tile: Int
    /// The zoom at which the scan starts to show and the one where it is fully shown.
    let fade: [Double]
    /// Level ("1", "2", "4") to tile name ("col_row") to the tile's sha.
    let levels: [String: [String: String]]
    /// Where a cropped panel photo lies in `photoSha`, as shares of it: left, top, width, height.
    let crop: [Double]?
    /// The photo's camera against the live mesh; nil when it does not fit it (no 3D magnifier then).
    var camera: ScanViewCamera?
}
