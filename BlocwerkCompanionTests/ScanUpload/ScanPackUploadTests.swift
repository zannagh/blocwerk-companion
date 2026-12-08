import CryptoKit
import Foundation
import Testing
@testable import Blocwerk

/// Small files go up in packs when the instance takes them: few requests instead of one a file, an older instance
/// unchanged, a refused pack sent file by file, and the pack itself as the instance reads it.
struct ScanPackUploadTests {
    private struct Rig {
        let package: ScanUploadPackage
        let server: FakeScanServer
        let sender: FakeScanFileSender
        let root = FileManager.default.temporaryDirectory.appending(path: "packs-\(UUID().uuidString)", directoryHint: .isDirectory)
        var uploader: ScanUploader

        init(packs: Bool = true, extraMaps: Int = 20) throws {
            package = try ScanUploadPackage.read(ScanUploadKit.package(extraMaps: extraMaps))
            server = FakeScanServer(package: package, packs: packs)
            sender = FakeScanFileSender(server: server)
            uploader = ScanUploader(
                api: ScanUploadAPI(client: ScanUploadKit.client(server.session, server.base), wallId: ScanUploadKit.wall),
                large: sender, small: sender)
            uploader.chunkRoot = root
            uploader.sleep = { _ in }
        }

        var smallNames: Set<String> {
            Set(package.files.values.filter { !$0.isLarge }.map(\.name))
        }

        var singlePuts: [String] {
            sender.sentNames.filter { !$0.hasSuffix("packs") }
        }
    }

    @Test func smallFilesGoUpInPacksAndTheScanIsReceived() async throws {
        let rig = try Rig()

        let state = try await rig.uploader.run(rig.package)

        #expect(state.isReceived)
        #expect(Set(rig.sender.packs.flatMap { $0 }) == rig.smallNames)
        #expect(rig.sender.packs.count == 1)
        #expect(rig.singlePuts.allSatisfy { !rig.smallNames.contains($0) })
    }

    @Test func anInstanceWithoutPacksGetsEveryFileOnItsOwn() async throws {
        let rig = try Rig(packs: false)

        _ = try await rig.uploader.run(rig.package)

        #expect(rig.sender.packs.isEmpty)
        #expect(Set(rig.singlePuts).isSuperset(of: rig.smallNames))
    }

    @Test func packsKeepToTheirSize() async throws {
        var rig = try Rig()
        rig.uploader.packBytes = 1_000

        _ = try await rig.uploader.run(rig.package)

        #expect(rig.sender.packs.count > 3)
        #expect(rig.sender.packs.allSatisfy { $0.count == 3 })
    }

    @Test func aRefusedPackIsSentFileByFile() async throws {
        let rig = try Rig()
        rig.sender.scriptAll(prefix: "pack@", .status(422, #"{"message":"Some files of the pack did not match the manifest.","problems":["x"]}"#))

        let state = try await rig.uploader.run(rig.package)

        #expect(state.isReceived)
        #expect(Set(rig.singlePuts).isSuperset(of: rig.smallNames))
    }

    @Test func aPackIsWrittenAsTheInstanceReadsIt() throws {
        let package = try ScanUploadPackage.read(ScanUploadKit.package())
        let files = package.files.values.filter { !$0.isLarge }.sorted { $0.name < $1.name }
        let root = FileManager.default.temporaryDirectory.appending(path: "packs-\(UUID().uuidString)")

        let pack = try ScanPackFiles.write(files, scanId: package.scanId, root: root)

        let data = try Data(contentsOf: pack.url)
        let length = Int(data[0..<8].reduce(UInt64(0)) { $0 << 8 | UInt64($1) })
        let index = try #require(try JSONSerialization.jsonObject(with: data[8..<(8 + length)]) as? [[String: Any]])
        let body = data[(8 + length)...]
        #expect(pack.bytes == Int64(data.count))
        #expect(index.map { $0["name"] as? String } == files.map(\.name))
        var offset = 0
        for (entry, file) in zip(index, files) {
            #expect(entry["offset"] as? Int == offset)
            #expect(entry["bytes"] as? Int == Int(file.bytes))
            let slice = body[(body.startIndex + offset)..<(body.startIndex + offset + Int(file.bytes))]
            #expect(SHA256.hash(data: slice).map { String(format: "%02x", $0) }.joined() == file.sha256)
            #expect(entry["sha256"] as? String == file.sha256)
            offset += Int(file.bytes)
        }
        ScanPackFiles.remove(pack)
        #expect(!FileManager.default.fileExists(atPath: pack.url.path(percentEncoded: false)))
    }

    @Test func thePlannerLeavesBigFilesAndLonePacksAlone() {
        let small = (0..<5).map { ScanUploadFile(name: "depth/d\($0).png", bytes: 400, sha256: "", url: URL(filePath: "/x")) }
        let big = ScanUploadFile(name: "raw/motion.csv", bytes: 20_000_000, sha256: "", url: URL(filePath: "/x"))

        #expect(ScanPackPlanner.packs(small + [big], maxBytes: nil).isEmpty)
        #expect(ScanPackPlanner.packs(small + [big], maxBytes: 64 * 1024 * 1024).map(\.count) == [5])
        #expect(ScanPackPlanner.packs(small, maxBytes: 1_000).map(\.count) == [2, 2])
    }

    @Test func aPackIsNamedByItsFilesAndAPackThatCannotBeWrittenLeavesNoFile() throws {
        let package = try ScanUploadPackage.read(ScanUploadKit.package())
        let files = package.files.values.filter { !$0.isLarge }.sorted { $0.name < $1.name }
        let root = FileManager.default.temporaryDirectory.appending(path: "packs-\(UUID().uuidString)")
        var broken = files
        broken[1].url = URL(filePath: "/nowhere/\(UUID().uuidString)")

        #expect(ScanPackFiles.id(files) == ScanPackFiles.id(files))
        #expect(ScanPackFiles.id(files) != ScanPackFiles.id(Array(files.dropFirst())))
        #expect(throws: (any Error).self) {
            _ = try ScanPackFiles.write(broken, scanId: package.scanId, root: root)
        }
        let left = (try? FileManager.default.subpathsOfDirectory(atPath: root.path(percentEncoded: false))) ?? []
        #expect(left.allSatisfy { !$0.hasSuffix(".pack") })
    }

    @Test func noPackFileIsLeftBehind() async throws {
        let rig = try Rig()

        _ = try await rig.uploader.run(rig.package)

        let left = (try? FileManager.default.subpathsOfDirectory(atPath: rig.root.path(percentEncoded: false))) ?? []
        #expect(left.allSatisfy { !$0.hasSuffix(".pack") })
    }

    @Test func aPackAnswerThatCannotBeReadAsksTheScansStateInsteadOfSendingEveryFileAgain() async throws {
        let rig = try Rig()
        rig.sender.scriptAll(prefix: "pack@", .unreadablePackAnswer)

        let state = try await rig.uploader.run(rig.package)

        #expect(state.isReceived)
        #expect(rig.sender.packs.count == 1)
        #expect(Set(rig.singlePuts).isDisjoint(with: rig.smallNames))
    }

    @Test func aPackIsWrittenUnderOneNameSoARelaunchFindsIt() throws {
        let package = try ScanUploadPackage.read(ScanUploadKit.package())
        let files = package.files.values.filter { !$0.isLarge }.sorted { $0.name < $1.name }
        let root = FileManager.default.temporaryDirectory.appending(path: "packs-\(UUID().uuidString)")

        let first = try ScanPackFiles.write(files, scanId: package.scanId, root: root)
        let again = try ScanPackFiles.write(files, scanId: package.scanId, root: root)

        #expect(first.url == again.url)
        #expect(first.url.lastPathComponent == ScanPackFiles.fileName(id: ScanPackFiles.id(files)))
        let folder = ScanChunkFiles.folder(scanId: package.scanId, root: root)
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path(percentEncoded: false)) == [first.url.lastPathComponent])
    }

    @Test func aLaunchKeepsThePackARunningTaskSendsAndRemovesAnOrphanedOne() throws {
        let scanId = UUID()
        let root = FileManager.default.temporaryDirectory.appending(path: "packs-\(UUID().uuidString)")
        let folder = ScanChunkFiles.folder(scanId: scanId, root: root)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for name in ["pack-aaaa.pack", "pack-bbbb.pack", "pack-1234.part"] {
            try Data([1]).write(to: folder.appending(path: name))
        }
        let running = [ScanTaskKey(origin: "https://x.test", wallId: UUID(), scanId: scanId, name: "pack@aaaa")]

        ScanChunkSweep.sweep(root: root, uploading: [scanId], running: running)

        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path(percentEncoded: false)) == ["pack-aaaa.pack"])
    }
}
