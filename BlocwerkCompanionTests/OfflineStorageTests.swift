import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct OfflineStorageTests {
    private let wallA = UUID(uuidString: "00000000-0000-0000-0000-00000000000a")!
    private let wallB = UUID(uuidString: "00000000-0000-0000-0000-00000000000b")!
    private let shaWallA = String(repeating: "a", count: 64)
    private let shaWallB = String(repeating: "b", count: 64)
    private let shaHolds = String(repeating: "c", count: 64)
    private let shaPhoto = String(repeating: "d", count: 64)
    private let shaShared = String(repeating: "e", count: 64)

    private func folder() -> URL {
        FileManager.default.temporaryDirectory.appending(path: "offline-\(UUID().uuidString)", directoryHint: .isDirectory)
    }

    private func index(wallSha: String, extra: [(String, String)] = []) -> Data {
        let docs = ([("wall", wallSha)] + extra).map { #"{"kind":"\#($0.0)","sha":"\#($0.1)","bytes":10,"cursor":"c"}"# }
        return Data(#"{"cursor":"c","docs":[\#(docs.joined(separator: ","))]}"#.utf8)
    }

    private func wallDocument(_ id: UUID, name: String, shas: [String]) -> Data {
        let panels = shas.enumerated().map {
            #"{"id":"\#(UUID().uuidString)","col":\#($0.offset),"row":0,"generation":1,"sha":"\#($0.element)","type":"photo"}"#
        }
        return Data(#"{"v":1,"wallId":"\#(id.uuidString)","name":"\#(name)","description":null,"angle":10,"generation":1,"photoSha":null,"panels":[\#(panels.joined(separator: ","))]}"#.utf8)
    }

    /// Two saved walls, one photo each plus one they share, a holds document for A and a stray photo.
    private func seed() -> (ShaFileStore, ShaFileStore) {
        let documents = ShaFileStore(folder: folder())
        let images = ShaFileStore(folder: folder())
        documents.save(index(wallSha: shaWallA, extra: [("holds", shaHolds)]), for: "index-\(wallA.uuidString).json")
        documents.save(wallDocument(wallA, name: "Alpha", shas: [shaPhoto, shaShared]), for: "wall-\(shaWallA).json")
        documents.save(Data(count: 100), for: "holds-\(shaHolds).json")
        documents.save(index(wallSha: shaWallB), for: "index-\(wallB.uuidString).json")
        documents.save(wallDocument(wallB, name: "Beta", shas: [shaShared]), for: "wall-\(shaWallB).json")
        images.save(Data(count: 1_000), for: "\(shaPhoto)-640")
        images.save(Data(count: 3_000), for: "\(shaShared)-640")
        images.save(Data(count: 500), for: "\(String(repeating: "f", count: 64))-640")
        return (documents, images)
    }

    @Test func theTotalIsEverythingOnDiskAndEachWallHasItsOwnShare() throws {
        let (documents, images) = seed()
        let report = OfflineStorageReader.read(documents: documents, images: images)
        let a = try #require(report.walls.first { $0.id == wallA })
        let b = try #require(report.walls.first { $0.id == wallB })
        #expect(a.name == "Alpha" && b.name == "Beta")
        #expect(a.isReady && b.isReady)
        #expect(a.photoCount == 2 && b.photoCount == 1)
        #expect(a.documentCount == 3)
        #expect(a.bytes > b.bytes)
        #expect(report.photoBytes == 4_500)
        #expect(report.total == report.documentBytes + report.photoBytes)
        #expect(report.walls.first?.id == wallA)
    }

    @Test func aPhotoTwoWallsShareIsNotFreedByRemovingOne() throws {
        let (documents, images) = seed()
        let report = OfflineStorageReader.read(documents: documents, images: images)
        let a = try #require(report.walls.first { $0.id == wallA })
        #expect(a.ownFiles.contains("photos/\(shaPhoto)-640"))
        #expect(!a.ownFiles.contains("photos/\(shaShared)-640"))
        #expect(a.ownFiles.contains("documents/holds-\(shaHolds).json"))
    }

    @Test func aWallWithoutItsDocumentIsNotReadyAndKeepsAGenericName() throws {
        let documents = ShaFileStore(folder: folder())
        documents.save(index(wallSha: shaWallA), for: "index-\(wallA.uuidString).json")
        let report = OfflineStorageReader.read(documents: documents, images: ShaFileStore(folder: folder()))
        let only = try #require(report.walls.first)
        #expect(!only.isReady)
        #expect(only.name == "Wall")
    }

    @Test func aFolderThatDoesNotExistIsEmpty() {
        let report = OfflineStorageReader.read(documents: ShaFileStore(folder: folder()), images: ShaFileStore(folder: folder()))
        #expect(report.isEmpty)
        #expect(report.total == 0)
    }

    @Test func removingAWallFreesItsOwnFilesAndLeavesTheOthers() async throws {
        let instance = URL(string: "https://offline-\(UUID().uuidString.prefix(8).lowercased()).test")!
        let documents = WallCaches.documents(for: instance)
        let images = WallCaches.images(partition: WallCaches.partition(for: instance))
        defer { WallCaches.clear(for: instance, discardingQueue: false) }
        let (seededDocuments, seededImages) = seed()
        for (name, _) in OfflineStorageReader.sizes(in: seededDocuments.folder) {
            documents.save(try #require(seededDocuments.data(for: name)), for: name)
        }
        for (name, _) in OfflineStorageReader.sizes(in: seededImages.folder) {
            images.save(try #require(seededImages.data(for: name)), for: name)
        }
        let model = OfflineStorageModel()
        await model.refresh(instance: instance)
        #expect(model.report.walls.count == 2)
        let alpha = try #require(model.report.walls.first { $0.id == wallA })
        await model.remove(alpha, instance: instance)
        #expect(model.report.walls.map(\.id) == [wallB])
        #expect(images.data(for: "\(shaPhoto)-640") == nil)
        #expect(images.data(for: "\(shaShared)-640") != nil)
    }

    @Test func clearingForgetsEveryWall() async throws {
        let instance = URL(string: "https://offline-\(UUID().uuidString.prefix(8).lowercased()).test")!
        let documents = WallCaches.documents(for: instance)
        documents.save(index(wallSha: shaWallA), for: "index-\(wallA.uuidString).json")
        let model = OfflineStorageModel()
        await model.refresh(instance: instance)
        #expect(model.report.walls.count == 1)
        await model.clear(instance: instance)
        #expect(model.report.isEmpty)
        #expect(model.isLoaded)
    }

    @Test func noInstanceHasNothingSaved() async {
        let model = OfflineStorageModel()
        await model.refresh(instance: nil)
        #expect(model.isLoaded)
        #expect(model.report.isEmpty)
    }

    @Test func theBreakdownCountsInTheSingular() {
        let wall = OfflineWallUsage(id: wallA, name: "A", bytes: 0, documentCount: 1, photoCount: 1, isReady: true, ownFiles: [])
        #expect(OfflineStorageText.breakdown(wall) == "1 document · 1 photo")
        let more = OfflineWallUsage(id: wallA, name: "A", bytes: 0, documentCount: 4, photoCount: 0, isReady: false, ownFiles: [])
        #expect(OfflineStorageText.breakdown(more) == "4 documents · 0 photos")
    }
}
