import Foundation
import Testing
import simd
@testable import Blocwerk

struct MeasuredWallAngleTests {
    private func segment(_ kind: WallSurfaceKind, lean degrees: Float, area: Float) -> WallSegment {
        let radians = degrees * .pi / 180
        return WallSegment(id: 0, kind: kind, normal: [0, -sin(radians), cos(radians)], centre: .zero, area: area)
    }

    @Test func theLargestWallOrOverhangCounts_notASideWall() {
        var model = WallModel()
        model.segments = [
            segment(.leftSideWall, lean: 0, area: 20), segment(.wall, lean: 0, area: 3),
            segment(.overhang, lean: 45.2, area: 8),
        ]
        #expect(model.mainAngle == 45)
    }

    @Test func aSlabIsNegative_andNoWallIsNil() {
        var model = WallModel()
        #expect(model.mainAngle == nil)
        model.segments = [segment(.wall, lean: -8, area: 4)]
        #expect(model.mainAngle == -8)
    }

    /// Through the real wall builder, so the sign of the normals is checked too.
    @Test func aMeshOfAFortyFiveDegreeOverhangReadsFortyFive() {
        let corners: [SIMD3<Float>] = [[0, 0, -2], [2, 0, -2], [2, 1.5, -0.5], [0, 1.5, -0.5]]
        var mesh = MeshSnapshot()
        for triangle in [
            SurfaceTriangle(a: corners[0], b: corners[1], c: corners[2]),
            SurfaceTriangle(a: corners[0], b: corners[2], c: corners[3]),
        ] {
            for piece in triangle.split(spacing: 0.08) {
                mesh.append(vertices: [piece.a, piece.b, piece.c], indices: [0, 1, 2], classifications: [1])
            }
        }
        var map = SurfelMap()
        map.setMesh(mesh)
        map.setReference(ReferencePlane(point: [1, 0.75, -1.25], normal: simd_normalize([0, -1, 1])))

        #expect(map.summary.wallAngle == 45)
    }

    @Test func words() {
        #expect(MeasuredAngleText.text(45) == "45°, overhang")
        #expect(MeasuredAngleText.text(-1) == "Vertical")
        #expect(MeasuredAngleText.text(2) == "Vertical")
        #expect(MeasuredAngleText.text(-8) == "8° slab")
    }
}

struct ScanUploadButtonTests {
    private let photo = ScanPhotoSource(url: URL(filePath: "/a.jpg"), cell: nil)

    @Test func offWithoutAnyPhoto_onWithANewOneOrOneAlreadyInTheScan() {
        #expect(!ScanPhotoChoice().allowsUpload(wallChosen: true, isStarting: false))
        #expect(ScanPhotoChoice(new: [photo]).allowsUpload(wallChosen: true, isStarting: false))
        #expect(ScanPhotoChoice(inScan: 1).allowsUpload(wallChosen: true, isStarting: false))
        #expect(!ScanPhotoChoice(new: [photo]).allowsUpload(wallChosen: false, isStarting: false))
        #expect(!ScanPhotoChoice(new: [photo]).allowsUpload(wallChosen: true, isStarting: true))
    }

    @Test func newPhotosReplaceTheScansOwn() {
        #expect(ScanPhotoChoice(new: [photo], inScan: 3).title == "1 photo of this wall goes with the scan")
        #expect(ScanPhotoChoice(inScan: 3).title == "3 photos already in this scan go with it")
    }
}

/// Which photos a scan upload may take along; with none the upload button stays off.
struct ScanUploadPhotoSourceTests {
    private let wallId = UUID()
    private let me = PanelPhotoOwner(accountId: UUID(), keyTag: "mine")

    private func store() -> PanelPhotoStore {
        PanelPhotoStore(partition: "w13-\(UUID().uuidString)", wallId: wallId)
    }

    @Test func noDraft_noPhotos() {
        #expect(ScanPhotoSource.of(store(), reader: me).isEmpty)
    }

    @Test func theReadersPhotosThatAreStillThere() throws {
        let store = store()
        defer { store.discard() }
        let name = try store.add(Data("photo".utf8))
        try store.save(PanelPhotoDraft(wallId: wallId, owner: me, waiting: [name, "gone.jpg"]))

        #expect(ScanPhotoSource.of(store, reader: me).map(\.url) == [store.url(name)])
        let other = PanelPhotoOwner(accountId: UUID(), keyTag: "theirs")
        #expect(ScanPhotoSource.of(store, reader: other).isEmpty)
    }
}
