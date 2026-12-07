import OSLog
import UIKit
import simd

/// The 3D magnifier of one panel: loads the mesh pieces and the texture as a press needs them and shows the mesh
/// around a spot. Anything missing or failing leaves the photo magnifier.
@MainActor
@Observable
final class ScanLensSession {
    let scene = ScanLensScene()
    private(set) var marks: [ScanLensMark<SIMD3<Double>>] = []
    /// Bumped on every new picture, so the marks layer redraws.
    private(set) var version = 0

    private let mesh: ScanViewMesh
    private let camera: ScanViewCamera
    private let fetch: @Sendable (String) async -> Data?
    private var pieces: [String: ScanMeshPiece] = [:]
    private var order: [String] = []
    private var texture: UIImage?
    private var cache = ScanLensMarkCache()

    /// How much mesh around the spot is shown (mm), and how many pieces are kept.
    private static let radius = 400.0
    private static let maxPieces = 48
    private static let textureSide: CGFloat = 2048
    /// Marks this many lens widths around the spot are placed (more come into view when tilted).
    private static let markReach = 1.5
    static let log = Logger(subsystem: "me.zannagh.blocwerk", category: "scanlens")

    init?(mesh: ScanViewMesh?, panel: ScanViewPanel, fetch: @escaping @Sendable (String) async -> Data?) {
        guard let mesh, let camera = panel.camera else {
            return nil
        }
        self.mesh = mesh
        self.camera = camera
        self.fetch = fetch
    }

    /// Shows the mesh at the photo pixel `at`, `span` photo pixels across; false where the camera does not fit, the
    /// ray meets no mesh, a file fails, or `current()` turned false meanwhile.
    func show(
        at: SIMD2<Double>, span: Double, marks wanted: [ScanLensMark<SIMD2<Double>>], current: () -> Bool
    ) async -> Bool {
        guard ScanLensMath.lensAllowed(camera.faces, at.x, at.y, span: span) else {
            return false
        }
        do {
            let ray = ScanLensMath.photoRay(camera, at.x, at.y)
            guard let hit = try await ScanLensMath.firstHit(ray, mesh.chunks, load: piece), current() else {
                return false
            }
            let spot = ray.at(hit)
            let near = ScanLensMath.chunksNear(spot, mesh.chunks, radius: Self.radius)
            var loaded: [(chunk: ScanViewChunk, piece: ScanMeshPiece)] = []
            for chunk in near {
                loaded.append((chunk, try await piece(chunk)))
            }
            let image = try await loadTexture()
            let close = ScanLensMarks.near(wanted, at, reach: span * Self.markReach)
            let (placed, grown) = await ScanLensMarks.placed(close, camera: camera, pieces: loaded, spot: spot, cache: cache)
            guard current() else {
                return false
            }
            scene.show(loaded.map(\.piece), texture: image)
            scene.aim(camera, px: at.x, py: at.y, span: span, spot: spot)
            cache = grown
            marks = placed
            version += 1
            return true
        } catch {
            return false
        }
    }

    func tilt(aroundUp: Double, aroundRight: Double) {
        scene.tilt(aroundUp: aroundUp, aroundRight: aroundRight)
        version += 1
    }

    private func piece(_ chunk: ScanViewChunk) async throws -> ScanMeshPiece {
        if let known = pieces[chunk.sha] {
            return known
        }
        Self.log.info("loading mesh piece \(chunk.sha.prefix(8), privacy: .public)")
        guard let data = await fetch(chunk.sha) else {
            throw ScanMeshReadError.notAPiece
        }
        let made = try await Self.read(data)
        pieces[chunk.sha] = made
        order.append(chunk.sha)
        if order.count > Self.maxPieces {
            pieces[order.removeFirst()] = nil
        }
        return made
    }

    @concurrent
    private static func read(_ data: Data) async throws -> ScanMeshPiece {
        try ScanMeshPiece(data: data)
    }

    private func loadTexture() async throws -> UIImage {
        if let texture {
            return texture
        }
        let longest = CGFloat(max(mesh.textureWidth, mesh.textureHeight, 1)), scale = min(1, Self.textureSide / longest)
        let size = CGSize(width: CGFloat(mesh.textureWidth) * scale, height: CGFloat(mesh.textureHeight) * scale)
        Self.log.info("loading mesh texture")
        guard let data = await fetch(mesh.texture), let image = await UIImage(data: data)?.byPreparingThumbnail(ofSize: size)
        else {
            throw ScanMeshReadError.notAPiece
        }
        texture = image
        return image
    }
}
