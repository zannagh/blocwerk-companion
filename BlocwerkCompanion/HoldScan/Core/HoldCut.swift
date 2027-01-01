/// One hold, cut out.
struct HoldCut: Sendable {
    var mesh: HoldMesh
    /// How far above the wall it was cut, in metres.
    var height: Float
    /// False when the piece still runs into the side of the box: wall or a touching neighbour is part of it.
    var isFree: Bool
    /// A touching neighbour was cut off along the crease between them.
    var isSplit = false
}
