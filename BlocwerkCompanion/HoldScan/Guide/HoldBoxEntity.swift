import RealityKit
import UIKit

/// The box round the hold, drawn as twelve thin edges over the camera picture.
@MainActor
final class HoldBoxEntity {
    let root = AnchorEntity(world: .zero)
    private var shown: HoldBox?

    func show(_ box: HoldBox?) {
        guard box != shown else {
            return
        }
        shown = box
        root.children.removeAll()
        guard let box else {
            return
        }
        let holder = Entity()
        holder.transform = Transform(matrix: box.frame)
        for edge in Self.edges(width: box.width, depth: box.depth) {
            holder.addChild(edge)
        }
        root.addChild(holder)
    }

    private static func edges(width: Float, depth: Float) -> [ModelEntity] {
        let thickness: Float = 0.002
        let half = width / 2
        let material = UnlitMaterial(color: .systemYellow)
        func edge(_ size: SIMD3<Float>, at place: SIMD3<Float>) -> ModelEntity {
            let entity = ModelEntity(mesh: .generateBox(size: simd_max(size, SIMD3(repeating: thickness))), materials: [material])
            entity.position = place
            return entity
        }
        return [Float(-1), 1].flatMap { a in
            [Float(-1), 1].flatMap { b in
                [
                    edge([width, 0, 0], at: [0, a * half, b > 0 ? depth : 0]),
                    edge([0, width, 0], at: [a * half, 0, b > 0 ? depth : 0]),
                    edge([0, 0, depth], at: [a * half, b * half, depth / 2]),
                ]
            }
        }
    }
}
