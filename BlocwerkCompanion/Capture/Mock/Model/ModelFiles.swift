import Foundation

/// The rows of a wall model as Blocwerk exports them: the geometry model (its `Json` column
/// holds wall-geometry.json) and the facet textures.
struct ModelFiles: Sendable {
    struct GeometryRow: Decodable {
        var Json: String
    }

    struct Geometry: Decodable {
        var segments: [Segment]
    }

    struct Segment: Decodable {
        var facets: [Facet]
    }

    struct Facet: Decodable {
        var id: String
        var origin: [Float]
        var u: [Float]
        var v: [Float]
        var normal: [Float]
    }

    struct TextureRow: Decodable {
        var FacetId: String
        var StoredPath: String
        var MaskStoredPath: String?
        var AMin: Float
        var AMax: Float
        var BMin: Float
        var BMax: Float
    }

    var facets: [Facet]
    var textures: [TextureRow]

    /// Reads `model.json` and `textures.json` from a model folder.
    init(folder: URL) throws {
        let row = try JSONDecoder().decode(GeometryRow.self, from: Data(contentsOf: folder.appending(path: "model.json")))
        let geometry = try JSONDecoder().decode(Geometry.self, from: Data(row.Json.utf8))
        facets = geometry.segments.flatMap(\.facets)
        textures = try JSONDecoder().decode(
            [TextureRow].self, from: Data(contentsOf: folder.appending(path: "textures.json")))
    }
}
