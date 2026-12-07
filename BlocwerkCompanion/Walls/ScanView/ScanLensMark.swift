/// A boulder's hold as the 3D magnifier draws it: its outline rings (photo pixels before they are placed, world mm
/// after), in its role's colour, plain (dashed) for a virtual or kept hold.
struct ScanLensMark<Point: Sendable>: Sendable {
    let colour: UInt32
    let plain: Bool
    let rings: [[Point]]
}
