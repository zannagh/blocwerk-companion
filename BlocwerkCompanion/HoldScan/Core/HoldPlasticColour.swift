import simd

/// The points of a hold's surface that show its plastic where that is clearly coloured. Chalk, dirt and glare take
/// colour away, and screws and rubber have next to none, so none of them may pull it.
///
/// Of the clearly coloured points the largest group of one hue is taken, and of that group those whose colour is nearly
/// as strong as the strongest: a smear of chalk keeps the hue but pales it, while a shadow keeps the strength. So lit
/// and shadowed plastic both stay, and the middle of them is the colour.
enum HoldPlasticColour {
    /// From the weakest channel to the strongest, and that as a share of the strongest.
    private static let leastChroma: Float = 0.12
    private static let leastStrength: Float = 0.35
    /// With fewer of all points in the group, the hold is grey, white or black with something coloured on it.
    private static let leastShare = 0.15
    /// Hues are counted in steps of 10 degrees, and a group is this many steps to each side of its middle.
    private static let steps = 36
    private static let reach = 2
    /// A colour this share as strong as the strongest is still the plastic's.
    private static let nearlyAsStrong: Float = 0.8

    /// - Returns: nil for a hold without such a group.
    static func points(among colours: [SIMD3<Float>]) -> [SIMD3<Float>]? {
        let coloured = colours.filter {
            $0.max() - $0.min() >= leastChroma && strength($0) >= leastStrength
        }
        var counts = Array(repeating: 0, count: steps)
        for colour in coloured {
            counts[step(of: colour)] += 1
        }
        let size = { (middle: Int) in
            (-reach...reach).reduce(0) { $0 + counts[(middle + $1 + steps) % steps] }
        }
        guard let middle = counts.indices.max(by: { size($0) < size($1) }),
              Double(size(middle)) >= leastShare * Double(colours.count)
        else {
            return nil
        }
        let group = coloured.filter {
            let apart = abs(step(of: $0) - middle)
            return min(apart, steps - apart) <= reach
        }
        // The ninth strongest in ten, not the very strongest, which may be a speck.
        let strongest = group.map(strength).sorted()[group.count * 9 / 10]
        return group.filter { strength($0) >= nearlyAsStrong * strongest }
    }

    static func strength(_ colour: SIMD3<Float>) -> Float {
        let high = colour.max()
        return high > 0 ? (high - colour.min()) / high : 0
    }

    /// The hue of a colour that is not grey, as a step round the circle from red.
    private static func step(of colour: SIMD3<Float>) -> Int {
        let (r, g, b) = (colour.x, colour.y, colour.z)
        let (high, chroma) = (colour.max(), colour.max() - colour.min())
        let sixths = high == r ? (g - b) / chroma : high == g ? 2 + (b - r) / chroma : 4 + (r - g) / chroma
        return (Int((sixths / 6 * Float(steps)).rounded(.down)) + steps) % steps
    }
}
