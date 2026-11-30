import simd

/// The strip of the whole wall as a small BGRA image, drawn away from the main thread so
/// showing it costs the same however large the mesh grows.
struct StripImage: Equatable, Sendable {
    static let width = 240
    static let height = 96

    var pixels: [UInt32]

    /// - Parameter tint: draws every cell in this tone instead of its coverage colour.
    init?(cells: [StripCell], tint: OverlayTone? = nil) {
        guard let bounds = StripBounds(cells) else {
            return nil
        }
        let scale = min(Float(Self.width) / bounds.width, Float(Self.height) / bounds.height)
        let left = (Float(Self.width) - bounds.width * scale) / 2
        let bottom = (Float(Self.height) + bounds.height * scale) / 2
        let side = max(Int((CoverageRules.surfelSize * scale).rounded(.up)), 1)
        pixels = Array(repeating: 0, count: Self.width * Self.height)
        // Worse colours last, so a gap shows even where cells overlap.
        for cell in cells.sorted(by: { $0.status > $1.status }) {
            let x = Int(left + (cell.position.x - bounds.minimum.x) * scale) - side / 2
            let y = Int(bottom - (cell.position.y - bounds.minimum.y) * scale) - side / 2
            fill(x: x, y: y, side: side, color: (tint ?? .coverage(cell.status)).bgra)
        }
    }

    private mutating func fill(x: Int, y: Int, side: Int, color: UInt32) {
        for row in max(y, 0)..<min(y + side, Self.height) {
            for column in max(x, 0)..<min(x + side, Self.width) {
                pixels[row * Self.width + column] = color
            }
        }
    }
}

extension OverlayTone {
    /// Opaque BGRA in one word, as the strip image stores it.
    var bgra: UInt32 {
        switch self {
        case .wall: 0xFF40_8CFA
        case .outline: 0xFFC8_CDD2
        case .coverage(let status): status.bgra
        }
    }
}

extension CoverageStatus {
    /// Opaque BGRA in one word, as the strip image stores it.
    var bgra: UInt32 {
        switch self {
        case .red: 0xFFED_3B36
        case .orange: 0xFFFA_8C21
        case .yellow: 0xFFFA_D629
        case .green: 0xFF33_C759
        }
    }
}
