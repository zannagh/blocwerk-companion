import Foundation
import Testing
import zlib
@testable import Blocwerk

struct PackageArchiveTests {
    private func makePackage() throws -> URL {
        let package = Fixtures.temporaryDirectory()
        try FileManager.default.createDirectory(
            at: package.appending(path: "depth"), withIntermediateDirectories: true)
        try Data("{}".utf8).write(to: package.appending(path: CaptureManifest.fileName))
        try Data(repeating: 7, count: 3_000_000).write(to: package.appending(path: "frames.jsonl"))
        try Data([1, 2, 3]).write(to: package.appending(path: "depth/f000000.png"))
        return package
    }

    private func uint32(_ data: Data, _ offset: Int) -> UInt32 {
        data[offset..<offset + 4].reversed().reduce(0) { $0 << 8 | UInt32($1) }
    }

    private func uint16(_ data: Data, _ offset: Int) -> Int {
        Int(data[offset + 1]) << 8 | Int(data[offset])
    }

    @Test func storesEveryFileUncompressedWithTheManifestFirst() async throws {
        let package = try makePackage()
        defer { try? FileManager.default.removeItem(at: package) }

        let archive = try await PackageArchiver.archive(package)
        defer { try? FileManager.default.removeItem(at: archive) }
        let data = try Data(contentsOf: archive)

        #expect(uint32(data, 0) == 0x0403_4b50)
        #expect(uint16(data, 8) == 0)
        let nameLength = uint16(data, 26)
        #expect(String(decoding: data[30..<30 + nameLength], as: UTF8.self) == "manifest.json")
        let end = data.count - 22
        #expect(uint32(data, end) == 0x0605_4b50)
        #expect(uint16(data, end + 10) == 3)
        let payload = 3_000_000 + 3 + 2
        #expect(data.count > payload && data.count < payload + 400)
    }

    @Test func refusesToExportWithoutSpaceForTheCopy() throws {
        let package = try makePackage()
        defer { try? FileManager.default.removeItem(at: package) }
        let files = try PackageArchiver.entryNames(in: package).map { package.appending(path: $0) }

        #expect(throws: ArchiveError.self) {
            try PackageArchiver.checkSpace(for: files, free: 3_500_000)
        }
        try PackageArchiver.checkSpace(for: files, free: 10_000_000)
    }

    @Test func recordsSizesAndChecksumsInTheLocalHeaders() async throws {
        let package = try makePackage()
        defer { try? FileManager.default.removeItem(at: package) }

        let archive = try await PackageArchiver.archive(package)
        defer { try? FileManager.default.removeItem(at: archive) }
        let data = try Data(contentsOf: archive)

        var offset = 0
        var names: [String] = []
        while uint32(data, offset) == 0x0403_4b50 {
            let size = Int(uint32(data, offset + 22))
            let nameLength = uint16(data, offset + 26)
            let start = offset + 30 + nameLength
            let body = data[start..<start + size]
            let crc = body.withUnsafeBytes { UInt32(crc32(0, $0.bindMemory(to: Bytef.self).baseAddress, uInt($0.count))) }
            #expect(uint32(data, offset + 14) == crc)
            names.append(String(decoding: data[offset + 30..<start], as: UTF8.self))
            offset = start + size
        }
        #expect(names == ["manifest.json", "depth/f000000.png", "frames.jsonl"])
    }

    @Test func leftFilesOfWallsAndHoldsAreRemoved() async throws {
        let folder = URL.temporaryDirectory.appending(path: "PackageArchiveTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        for name in ["wall.bwscan", "Hold-1-wallGuide.zip", "Hold-1.usdz", "plan.pdf"] {
            try Data([1]).write(to: folder.appending(path: name))
        }

        await PackageArchiver.removeStaleArchives(in: folder)

        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path) == ["plan.pdf"])
    }
}
