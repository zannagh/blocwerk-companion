import Foundation
import simd

/// The file's one scene, node, mesh and material, as the server's writer lays them out.
struct ProductModelScene {
    let json: ProductModelJSON
    let binary: Data

    static let maxPoints = 200_000
    static let maxCorners = 600_000

    func mesh() throws -> ProductModelMesh {
        try checkOneOfEach()
        let numbers = try ProductModelAccessors(json: json, binary: binary)
        let primitive = try json.only("meshes").only("primitives")
        let attributes = try primitive.object("attributes")
        guard try primitive.int("mode", or: 4) == 4, try primitive.int("material", or: 0) == 0, !primitive.has("targets"),
              attributes.keys.isSubset(of: ["POSITION", "NORMAL", "TEXCOORD_0"])
        else {
            throw ProductModelReadError()
        }
        let xyz = try numbers.floats(try attributes.int("POSITION"), type: "VEC3", width: 3, atMost: Self.maxPoints)
        let points = xyz.count / 3
        let normals = attributes.has("NORMAL")
            ? try numbers.floats(try attributes.int("NORMAL"), type: "VEC3", width: 3, atMost: Self.maxPoints) : []
        let uvs = try numbers.floats(try attributes.int("TEXCOORD_0"), type: "VEC2", width: 2, atMost: Self.maxPoints)
        guard normals.isEmpty || normals.count == xyz.count, uvs.count == points * 2 else {
            throw ProductModelReadError()
        }
        let corners = try numbers.indices(try primitive.int("indices"), points: points, atMost: Self.maxCorners)
        let material = try ProductModelMaterial(json: json, numbers: numbers)
        return ProductModelMesh(
            positions: Self.triples(xyz), normals: Self.triples(normals),
            uvs: stride(from: 0, to: uvs.count, by: 2).map { SIMD2(uvs[$0], uvs[$0 + 1]) }, indices: corners,
            color: material.color, picture: material.picture)
    }

    /// One scene of one node that puts the one mesh where it is: nothing moved, turned or drawn twice.
    private func checkOneOfEach() throws {
        let node = try json.only("nodes")
        guard try json.object("asset").string("version") == "2.0", !json.has("extensionsRequired"),
              !json.has("extensionsUsed"), try json.int("scene", or: 0) == 0,
              try json.only("scenes").numbers("nodes") == [0], node.keys == ["mesh"], try node.int("mesh") == 0
        else {
            throw ProductModelReadError()
        }
    }

    private static func triples(_ values: [Float]) -> [SIMD3<Float>] {
        stride(from: 0, to: values.count, by: 3).map { SIMD3(values[$0], values[$0 + 1], values[$0 + 2]) }
    }
}
