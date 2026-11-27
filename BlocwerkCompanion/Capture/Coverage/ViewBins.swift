/// From where a patch was seen, relative to the patch itself.
struct ViewBins: OptionSet, Hashable, Sendable {
    let rawValue: UInt8

    static let frontal = ViewBins(rawValue: 1 << 0)
    static let fromLeft = ViewBins(rawValue: 1 << 1)
    static let fromRight = ViewBins(rawValue: 1 << 2)
    static let fromAbove = ViewBins(rawValue: 1 << 3)
    static let fromBelow = ViewBins(rawValue: 1 << 4)

    static let oblique: ViewBins = [.fromLeft, .fromRight, .fromAbove, .fromBelow]

    var obliqueCount: Int {
        intersection(Self.oblique).rawValue.nonzeroBitCount
    }
}
