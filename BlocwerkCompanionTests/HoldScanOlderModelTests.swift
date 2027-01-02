@testable import Blocwerk
import Foundation
import simd
import Testing

/// Models an older build computed are closed from their own files.
@MainActor
struct HoldScanOlderModelTests {
    private let store = HoldScanStore(root: .temporaryDirectory.appending(path: "HoldScanOlder-\(UUID().uuidString)"))

    @Test func anOlderModelIsClosedWithoutComputingAndTheLinkSaysItIsOlder() async throws {
        defer { try? FileManager.default.removeItem(at: store.root) }
        let mesh = try HoldScanClosingShapes.dome()
        let item = try scan(of: mesh, link: true)
        let library = HoldScanLibrary(store: store, compute: { _, _ in throw HoldScanError.emptyModel })

        await library.closeOlderModel(of: item.id)

        let record = try #require(library.item(item.id)?.record)
        #expect(record.result?.closed == true)
        #expect(record.result?.triangles ?? 0 > mesh.triangleCount)
        // Taller only by the way down to the wall, and as wide as before.
        #expect(abs((record.result?.size.z ?? 0) - mesh.size.z - HoldCutter.heights[0]) < 1e-4)
        #expect(abs((record.result?.size.x ?? 0) - mesh.size.x) < 1e-4)
        #expect(record.link?.isOfOlderShape == true)
        let read = try HoldModelFile.read(item.folder.model)
        #expect(read.mesh.triangleCount == mesh.triangleCount)
        HoldScanClosingShapes.expectClosedBody(read.mesh, try #require(read.closing))
        #expect(try FileManager.default.contentsOfDirectory(atPath: item.folder.url.path)
            .allSatisfy { !$0.hasSuffix("closed") })
    }

    @Test func aFileThatDoesNotAllowItStaysAndIsSaidToBeOpen() async throws {
        defer { try? FileManager.default.removeItem(at: store.root) }
        // Reaches down to the wall itself: not a model cut from it.
        var mesh = try HoldScanClosingShapes.dome()
        mesh.positions = mesh.positions.map { $0 - [0, 0, 0.02] }
        let item = try scan(of: mesh, link: false)
        let before = try Data(contentsOf: item.folder.model)
        let library = HoldScanLibrary(store: store)

        await library.closeOlderModel(of: item.id)

        #expect(library.item(item.id)?.record.result?.closed == false)
        #expect(try Data(contentsOf: item.folder.model) == before)
    }

    @Test func aLooseHoldGetsNoBack() async throws {
        defer { try? FileManager.default.removeItem(at: store.root) }
        let item = try scan(of: HoldScanClosingShapes.dome(), link: false, way: .looseObject)
        let before = try Data(contentsOf: item.folder.model)
        let library = HoldScanLibrary(store: store)

        await library.closeOlderModel(of: item.id)

        #expect(library.item(item.id)?.record.result?.closed == nil)
        #expect(try Data(contentsOf: item.folder.model) == before)
    }

    private func scan(of mesh: HoldMesh, link: Bool, way: HoldScanWay = .wallGuide) throws -> HoldScanItem {
        let item = try store.create(way: way, device: "iPhone17,1", system: "27.3")
        try HoldModelFile(mesh: mesh).write(to: item.folder.model)
        var record = item.record
        record.state = .computed
        record.result = HoldScanResult(
            pictures: 30, size: mesh.size, triangles: mesh.triangleCount, modelBytes: 1,
            cutHeight: way.isOnWall ? HoldCutter.heights[0] : nil)
        if link {
            record.link = HoldScanLink(
                instance: "a", host: "b", wallId: UUID(), wallName: "c", productId: UUID(), productName: "d")
        }
        try item.folder.write(record)
        return try #require(store.items().first { $0.id == item.id })
    }
}
