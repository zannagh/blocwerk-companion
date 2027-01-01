import Foundation
import RealityKit
import simd

/// Where the hold lies in the computed model: found by comparing the computed camera places with the phone's own.
struct HoldPlacement: Sendable {
    /// Width of the box where nobody set one (Apple's capture of an area). The cut frees the hold inside it.
    static let areaWidth: Float = 0.45

    var fit: SimilarityFit
    /// In the phone's world, in metres.
    var box: HoldBox
    var placedPictures: Int
    /// How far in front of the depth sensor's plane the pictures found the wall, in metres; negative behind it. Only
    /// when that is more than `usualOffset`.
    var wallOffset: Float?

    private static let usualOffset: Float = 0.02

    /// - Parameters:
    ///   - known: the phone's camera place for each picture number.
    ///   - points: the computed point cloud, in the model's world.
    ///   - marked: the box from the app's own guide.
    static func find(
        known: [Int: simd_float4x4], computed: [Int: SIMD3<Float>], points: [SIMD3<Float>], marked: HoldBox?
    ) throws -> HoldPlacement {
        let pairs = computed.keys.sorted().compactMap { number in
            known[number].map { pose in
                PointPair(from: SIMD3(pose.columns.3.x, pose.columns.3.y, pose.columns.3.z), to: computed[number]!)
            }
        }
        guard let fit = SimilarityFit.robustFit(pairs) else {
            throw HoldScanError.notPlaced
        }
        guard let middle = marked?.centre ?? ViewCentre.of(Array(known.values)) else {
            throw HoldScanError.noWall
        }
        let width = marked?.width ?? areaWidth
        // The wall round the hold, not a corner of the gym behind the climber.
        let near = points.map { fit.undo($0) }.filter { simd_distance($0, middle) < width * 1.5 }
        // The depth sensor is millimetres to centimetres off; the pictures know better where the wall is.
        let wall = if let marked {
            ModelWall.find(in: near, marked: marked)
        } else {
            PlaneFit.wall(in: near, tolerance: 0.003)
        }
        guard let plane = wall ?? marked?.plane, let camera = pairs.first?.from else {
            throw HoldScanError.noWall
        }
        let box = HoldBox(plane: plane.facing(camera), around: middle, width: width)
        let offset = marked.map { $0.plane.facing(camera).height(of: box.centre) } ?? 0
        return HoldPlacement(
            fit: fit, box: box, placedPictures: pairs.count, wallOffset: abs(offset) > usualOffset ? offset : nil)
    }

    /// The box in the model's world, along the model's axes: it holds the marked box whole.
    var modelBounds: BoundingBox {
        let corners = box.corners(behind: 0.01).map { fit.apply($0) }
        return BoundingBox(
            min: corners.reduce(corners[0]) { simd_min($0, $1) }, max: corners.reduce(corners[0]) { simd_max($0, $1) })
    }

    /// The mesh in the hold's own axes and in metres, without what lies outside the box.
    func inOwnAxes(_ mesh: HoldMesh) -> HoldMesh {
        let toOwn = box.frame.inverse
        let turn = simd_quatf(toOwn) * fit.rotation.inverse
        var moved = mesh
        moved.positions = mesh.positions.map {
            let own = toOwn * SIMD4(fit.undo($0), 1)
            return SIMD3(own.x, own.y, own.z)
        }
        moved.normals = mesh.normals.map { turn.act($0) }
        let half = box.width / 2
        for axis in 0..<2 {
            moved = PlaneCutter.cut(moved) { half - $0[axis] }
            moved = PlaneCutter.cut(moved) { half + $0[axis] }
        }
        let depth = box.depth
        return PlaneCutter.cut(moved) { depth - $0.z }
    }
}
