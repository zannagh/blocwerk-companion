/// The open video piece of the segment being recorded.
struct SegmentOutput {
    let video: any VideoEncoding
    /// Session time of the piece's first frame.
    let pieceStart: Double
    /// Index into the manifest's segments.
    let index: Int
}
