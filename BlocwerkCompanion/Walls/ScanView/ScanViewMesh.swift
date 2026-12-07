import Foundation

/// The wall's scan mesh: one texture and the pieces (`BWM1`, see `ScanMeshPiece`), each with its box in mm.
struct ScanViewMesh: Decodable, Hashable, Sendable {
    let texture: String
    let textureWidth: Int
    let textureHeight: Int
    let chunks: [ScanViewChunk]
}
