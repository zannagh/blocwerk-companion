import RealityKit
import UIKit

/// The synthetic wall as a RealityKit entity: one model per colour.
enum SyntheticWallEntity {
    @MainActor
    static func make(_ wall: SyntheticWall) -> Entity {
        let root = Entity()
        let groups = Dictionary(grouping: wall.triangles) { item in
            SIMD3<Int>(Int(item.color.x * 255), Int(item.color.y * 255), Int(item.color.z * 255))
        }
        for (key, items) in groups.sorted(by: { ($0.key.x, $0.key.y, $0.key.z) < ($1.key.x, $1.key.y, $1.key.z) }) {
            var descriptor = MeshDescriptor(name: "wall")
            descriptor.positions = MeshBuffers.Positions(items.flatMap { [$0.triangle.a, $0.triangle.b, $0.triangle.c] })
            descriptor.primitives = .triangles(Array(0..<UInt32(items.count * 3)))
            guard let mesh = try? MeshResource.generate(from: [descriptor]) else {
                continue
            }
            let color = UIColor(
                red: CGFloat(key.x) / 255, green: CGFloat(key.y) / 255, blue: CGFloat(key.z) / 255, alpha: 1)
            var material = SimpleMaterial(color: color, roughness: 0.9, isMetallic: false)
            material.faceCulling = .none
            root.addChild(ModelEntity(mesh: mesh, materials: [material]))
        }
        return root
    }

    @MainActor
    static func light() -> Entity {
        let light = DirectionalLight()
        light.light.intensity = 2500
        light.look(at: [0, 0, 0], from: [1.5, 4, 3], relativeTo: nil)
        return light
    }
}
