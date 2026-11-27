import Foundation
import RealityKit
import simd

/// A real wall's model as the mock scene: its textured facets, cut into 10 cm cells where the
/// texture mask has surface, plus a floor. Loaded from a folder at run time; the files never
/// go into the app or the repository.
struct ModelScene: MockScene {
    static let cellSize: Float = 0.1

    var triangles: [ColoredTriangle]
    var textures: [ModelTexture]
    var facets: [ModelFacet]
    var path: MockCameraPath
    var overview: simd_float4x4
    var title = "wall model"

    @MainActor
    func makeEntity() -> Entity {
        ModelSceneEntity.make(self)
    }

    /// Reads the model; slow (decodes the textures), so off the main actor.
    @concurrent
    static func load(from folder: URL) async throws -> ModelScene {
        let files = try ModelFiles(folder: folder)
        let placement = ModelPlacement(files.facets)
        var facets: [ModelFacet] = []
        var textures: [ModelTexture] = []
        var triangles: [ColoredTriangle] = []
        for row in files.textures {
            guard let facet = files.facets.first(where: { $0.id == row.FacetId }).map(placement.facet),
                  let texture = ModelImageDecoder.texture(
                      image: folder.appending(path: "files/\(row.StoredPath)"),
                      mask: row.MaskStoredPath.map { folder.appending(path: "files/\($0)") },
                      a: (row.AMin / 1000)...(row.AMax / 1000), b: (row.BMin / 1000)...(row.BMax / 1000))
            else {
                continue
            }
            triangles += ModelCells.triangles(facet: facet, texture: texture, index: textures.count)
            facets.append(facet)
            textures.append(texture)
        }
        triangles += ModelCells.floor(around: triangles)
        let path = FacetPathPlanner.path(for: facets, textures: textures, scene: triangles)
        return ModelScene(
            triangles: triangles, textures: textures, facets: facets, path: path,
            overview: FacetPathPlanner.overview(for: facets, textures: textures),
            title: "wall model (\(folder.lastPathComponent))")
    }
}
