import SceneKit
import UIKit
import simd

/// The SceneKit side of the 3D magnifier (the web's `scan-lens.js`): the mesh pieces around a spot, seen at first
/// exactly as the photo's camera sees `span` photo pixels around it, then tilted around the spot. The marks are
/// projected with the same camera, so they cannot drift from the picture.
@MainActor
final class ScanLensScene {
    let scene = SCNScene()
    let cameraNode = SCNNode()
    private let group = SCNNode()
    private var camera: ScanViewCamera?
    private var spot = SIMD3<Double>.zero
    /// The undistorted centre and half size of the view, in camera units at z = 1.
    private var centre = SIMD2<Double>.zero
    private var half = 1.0
    private var turn = simd_quatd(ix: 0, iy: 0, iz: 0, r: 1)

    static let maxTilt = 1.0
    private static let near = 50.0, far = 20_000.0

    init() {
        scene.background.contents = UIColor.clear
        scene.rootNode.addChildNode(group)
        cameraNode.camera = SCNCamera()
        scene.rootNode.addChildNode(cameraNode)
    }

    func show(_ pieces: [ScanMeshPiece], texture: UIImage) {
        group.childNodes.forEach { $0.removeFromParentNode() }
        let material = SCNMaterial()
        material.diffuse.contents = texture
        material.lightingModel = .constant
        material.isDoubleSided = true
        for piece in pieces {
            let geometry = SCNGeometry(
                sources: [
                    SCNGeometrySource(vertices: piece.positions.map { SCNVector3($0.x, $0.y, $0.z) }),
                    SCNGeometrySource(textureCoordinates: piece.uvs.map { CGPoint(x: CGFloat($0.x), y: CGFloat($0.y)) }),
                ],
                elements: [SCNGeometryElement(indices: piece.indices, primitiveType: .triangles)])
            geometry.materials = [material]
            group.addChildNode(SCNNode(geometry: geometry))
        }
    }

    /// Stands where the photo was taken and shows the `span` photo pixels around (px, py), untilted.
    func aim(_ camera: ScanViewCamera, px: Double, py: Double, span: Double, spot: SIMD3<Double>) {
        self.camera = camera
        self.spot = spot
        centre = ScanLensMath.pixelToCamera(camera, px, py)
        half = span / 2 / camera.f
        let r = camera.r, eye = ScanLensMath.eye(camera)
        // OpenCV axes to SceneKit's: y up and the camera looking along -z.
        cameraNode.simdTransform = simd_float4x4(columns: (
            SIMD4(Float(r[0]), Float(r[1]), Float(r[2]), 0),
            SIMD4(Float(-r[3]), Float(-r[4]), Float(-r[5]), 0),
            SIMD4(Float(-r[6]), Float(-r[7]), Float(-r[8]), 0),
            SIMD4(Float(eye.x), Float(eye.y), Float(eye.z), 1)))
        let n = Self.near, f = Self.far
        let l = (centre.x - half) * n, rt = (centre.x + half) * n, top = (half - centre.y) * n, bottom = (-half - centre.y) * n
        cameraNode.camera?.projectionTransform = SCNMatrix4(simd_float4x4(columns: (
            SIMD4(Float(2 * n / (rt - l)), 0, 0, 0),
            SIMD4(0, Float(2 * n / (top - bottom)), 0, 0),
            SIMD4(Float((rt + l) / (rt - l)), Float((top + bottom) / (top - bottom)), Float(-(f + n) / (f - n)), -1),
            SIMD4(0, 0, Float(-2 * f * n / (f - n)), 0))))
        tilt(aroundUp: 0, aroundRight: 0)
    }

    /// Turns the mesh around the spot: about the photo's up axis, then its right axis (radians, at most 1 each).
    func tilt(aroundUp: Double, aroundRight: Double) {
        guard let camera else {
            return
        }
        let r = camera.r, clamp = { (v: Double) in min(max(v, -Self.maxTilt), Self.maxTilt) }
        let right = SIMD3(r[0], r[1], r[2]), up = -SIMD3(r[3], r[4], r[5])
        turn = simd_quatd(angle: clamp(aroundRight), axis: right) * simd_quatd(angle: clamp(aroundUp), axis: up)
        let rotation = simd_float4x4(simd_quatf(vector: SIMD4<Float>(turn.vector)))
        let shift = SIMD3<Float>(spot - turn.act(spot))
        group.simdTransform = simd_float4x4(columns: (
            rotation.columns.0, rotation.columns.1, rotation.columns.2, SIMD4(shift, 1)))
    }

    /// Where a world point shows in a lens `size` points wide, after the tilt; nil behind the camera.
    func project(_ world: SIMD3<Double>, size: CGFloat) -> CGPoint? {
        guard let camera else {
            return nil
        }
        let turned = spot + turn.act(world - spot)
        let c = ScanLensMath.rotation(camera) * turned + ScanLensMath.translation(camera)
        guard c.z > 1e-6 else {
            return nil
        }
        let u = (c.x / c.z - centre.x + half) / (2 * half), v = (c.y / c.z - centre.y + half) / (2 * half)
        return CGPoint(x: u * size, y: v * size)
    }
}
