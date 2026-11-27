/// From where a patch was seen, relative to the patch itself.
struct ViewBins: OptionSet, Hashable, Sendable {
    let rawValue: UInt8

    static let frontal = ViewBins(rawValue: 1 << 0)
    static let fromLeft = ViewBins(rawValue: 1 << 1)
    static let fromRight = ViewBins(rawValue: 1 << 2)
    static let fromAbove = ViewBins(rawValue: 1 << 3)
    static let fromBelow = ViewBins(rawValue: 1 << 4)
    /// The camera was clearly below the patch, in world terms (gravity), whatever the patch's
    /// own bin. Patches facing down need it; it is not an oblique direction.
    static let lookingUp = ViewBins(rawValue: 1 << 5)

    static let oblique: ViewBins = [.fromLeft, .fromRight, .fromAbove, .fromBelow]

    /// Every bin with the name the manifest uses for it.
    static let named: [(String, ViewBins)] = [
        ("frontal", .frontal), ("fromLeft", .fromLeft), ("fromRight", .fromRight),
        ("fromAbove", .fromAbove), ("fromBelow", .fromBelow), ("lookingUp", .lookingUp),
    ]

    var obliqueCount: Int {
        intersection(Self.oblique).rawValue.nonzeroBitCount
    }
}
