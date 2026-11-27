import CoreGraphics
import RealityKit
import UIKit

/// The model's cells as RealityKit meshes, one per facet texture, plus the floor.
enum ModelSceneEntity {
    @MainActor
    static func make(_ scene: ModelScene) -> Entity {
        let root = Entity()
        for (index, texture) in scene.textures.enumerated() {
            let cells = scene.triangles.filter { $0.texture?.index == index }
            if let entity = model(cells, texture: texture) {
                root.addChild(entity)
            }
        }
        let floor = scene.triangles.filter { !$0.isWall }
        if let entity = model(floor, texture: nil) {
            root.addChild(entity)
        }
        return root
    }

    @MainActor
    private static func model(_ cells: [ColoredTriangle], texture: ModelTexture?) -> ModelEntity? {
        guard !cells.isEmpty else {
            return nil
        }
        var descriptor = MeshDescriptor(name: "model")
        descriptor.positions = MeshBuffers.Positions(cells.flatMap { [$0.triangle.a, $0.triangle.b, $0.triangle.c] })
        // RealityKit's texture coordinates run up from the bottom.
        let coordinates = cells.flatMap { cell -> [SIMD2<Float>] in
            guard let ref = cell.texture else {
                return [.zero, .zero, .zero]
            }
            return [ref.a, ref.b, ref.c].map { SIMD2($0.x, 1 - $0.y) }
        }
        descriptor.textureCoordinates = MeshBuffers.TextureCoordinates(coordinates)
        descriptor.primitives = .triangles(Array(0..<UInt32(cells.count * 3)))
        guard let mesh = try? MeshResource.generate(from: [descriptor]) else {
            return nil
        }
        var material = UnlitMaterial(color: UIColor(red: 0.2, green: 0.22, blue: 0.28, alpha: 1))
        if let texture, let image = image(of: texture),
           let resource = try? TextureResource(image: image, options: .init(semantic: .color)) {
            material.color = .init(tint: .white, texture: .init(resource))
        }
        material.faceCulling = .none
        return ModelEntity(mesh: mesh, materials: [material])
    }

    private static func image(of texture: ModelTexture) -> CGImage? {
        let data = texture.pixels.withUnsafeBytes { Data($0) }
        guard let provider = CGDataProvider(data: data as CFData) else {
            return nil
        }
        let info = CGImageAlphaInfo.noneSkipFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
        return CGImage(
            width: texture.width, height: texture.height, bitsPerComponent: 8, bitsPerPixel: 32,
            bytesPerRow: texture.width * 4, space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGBitmapInfo(rawValue: info), provider: provider, decode: nil,
            shouldInterpolate: true, intent: .defaultIntent)
    }
}
