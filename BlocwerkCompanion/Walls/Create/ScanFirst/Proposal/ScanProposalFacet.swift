import Foundation

/// A surface of a proposed model, or an unsure piece (then `reason` and `areaM2` are set and `id` is what to keep).
struct ScanProposalFacet: Decodable, Equatable, Sendable, Identifiable {
    let id: String
    /// "Main surface", "Kickboard", "Surface 2"; for an unsure piece why it is unsure.
    let name: String
    /// Measured tilt from vertical; positive leans over the climber.
    let angleDeg: Double?
    let widthMm: Double
    let heightMm: Double
    /// Its outline in the front view, [x, z] per corner.
    let frontMm: [[Double]]
    let reason: String?
    let areaM2: Double?

    /// "Main surface 3.10 × 2.60 m, 30° overhang".
    var line: String {
        let size = "\(Self.metres(widthMm)) × \(Self.metres(heightMm)) m"
        guard let angleDeg else {
            return "\(name) \(size)"
        }
        let degrees = Int(abs(angleDeg).rounded())
        let lean = degrees == 0 ? "vertical" : angleDeg > 0 ? "\(degrees)° overhang" : "\(degrees)° slab"
        return "\(name) \(size), \(lean)"
    }

    static func metres(_ mm: Double) -> String {
        (mm / 1000).formatted(.number.precision(.fractionLength(2)).locale(Locale(identifier: "en_GB")))
    }
}
