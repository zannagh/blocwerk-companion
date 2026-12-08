import CryptoKit
import Foundation
import Testing
@testable import Blocwerk

/// Large files go up in chunks from where the instance's bytes end: in order, resumed after a break, asked again after
/// a refused chunk, started once more after a refused whole-file hash, with every chunk file removed afterwards.
struct ScanChunkedUploadTests {
    private struct Rig {
        let package: ScanUploadPackage
        let server: FakeScanServer
        let sender: FakeScanFileSender
        let chunks = FileManager.default.temporaryDirectory.appending(path: "chunks-\(UUID().uuidString)", directoryHint: .isDirectory)
        let sleeps = Recorder<Duration>()
        var uploader: ScanUploader

        init() throws {
            package = try ScanUploadPackage.read(ScanUploadKit.package(large: 4_000))
            server = FakeScanServer(package: package)
            sender = FakeScanFileSender(server: server)
            uploader = ScanUploader(
                api: ScanUploadAPI(client: ScanUploadKit.client(server.session, server.base), wallId: ScanUploadKit.wall),
                large: sender, small: sender)
            uploader.chunkBytes = 1_500
            uploader.chunkRoot = chunks
            let sleeps = sleeps
            uploader.sleep = { _ = sleeps.add($0) }
        }

        /// The ranges sent for one file, in order.
        func ranges(_ name: String) -> [String] {
            sender.requests.filter { $0.url?.path().hasSuffix("/files/\(name)") == true }
                .compactMap { $0.value(forHTTPHeaderField: "Content-Range") }
        }
    }

    private let video = "video/seg0-000.mov"

    @Test func aLargeFileGoesUpInChunksEachWithItsHash() async throws {
        let rig = try Rig()

        let state = try await rig.uploader.run(rig.package)

        #expect(state.isReceived)
        #expect(rig.ranges(video) == ["bytes 0-1499/4000", "bytes 1500-2999/4000", "bytes 3000-3999/4000"])
        let data = try Data(contentsOf: try #require(rig.package.files[video]).url)
        let first = try #require(rig.sender.requests.first { $0.value(forHTTPHeaderField: "Content-Range") == "bytes 0-1499/4000" && $0.url?.path().hasSuffix(video) == true })
        #expect(first.value(forHTTPHeaderField: "X-Chunk-SHA256") == SHA256.hash(data: data[0..<1500]).map { String(format: "%02x", $0) }.joined())
        #expect(first.value(forHTTPHeaderField: "X-Content-SHA256") == nil)
        #expect(rig.ranges("depth/d000001.png").isEmpty)
    }

    @Test func aBrokenUploadGoesOnFromTheInstancesBytes() async throws {
        let rig = try Rig()
        rig.server.hold(video, bytes: 1_500)

        _ = try await rig.uploader.run(rig.package)

        #expect(rig.ranges(video) == ["bytes 1500-2999/4000", "bytes 3000-3999/4000"])
    }

    @Test func aChunkRefusedBecauseTheInstanceHoldsOtherBytesGoesOnFromThem() async throws {
        let rig = try Rig()
        rig.sender.script("\(video)@1500", .conflict(holding: 3_000))

        let state = try await rig.uploader.run(rig.package)

        #expect(state.isReceived)
        #expect(rig.ranges(video) == ["bytes 0-1499/4000", "bytes 1500-2999/4000", "bytes 3000-3999/4000"])
        #expect(rig.sleeps.all.isEmpty)
    }

    @Test func aServerShortOfSpaceIsWaitedOutLongerEachTimeAndTheUploadGoesOn() async throws {
        let rig = try Rig()
        let full = #"{"message":"The server does not have enough free space for this scan right now. Try again later."}"#
        rig.sender.script("\(video)@1500", .status(409, full), .status(409, full), .status(409, full), .status(409, full))

        let state = try await rig.uploader.run(rig.package)

        #expect(state.isReceived)
        #expect(rig.ranges(video) == ["bytes 0-1499/4000"] + Array(repeating: "bytes 1500-2999/4000", count: 5) + ["bytes 3000-3999/4000"])
        #expect(rig.sleeps.all == [.seconds(30), .seconds(120), .seconds(300), .seconds(300)])
    }

    @Test func aServerShortOfSpaceIsAskedAgainWhenItsRetryAfterSays() async throws {
        let rig = try Rig()
        rig.sender.script("\(video)@1500", .status(409, #"{"message":"full"}"#, retryAfter: 45))

        let state = try await rig.uploader.run(rig.package)

        #expect(state.isReceived)
        #expect(rig.sleeps.all == [.seconds(45)])
    }

    @Test func aScanWhoseFilesTheServerRemovedStopsAndAsksForANewScan() async throws {
        let rig = try Rig()
        rig.sender.script("\(video)@1500", .status(410, #"{"message":"gone"}"#))

        await #expect(throws: ScanUploadError.refused(status: 410, message: ScanUploadError.goneMessage, problems: [])) {
            _ = try await rig.uploader.run(rig.package)
        }
        #expect(ScanUploadError.answer(status: 410, body: Data(), retryAfter: nil).message.contains("Start a new scan"))
    }

    @Test func aWholeFileRefusedForItsHashStartsOnceMoreFromItsFirstByteThenStops() async throws {
        let rig = try Rig()
        rig.sender.script("\(video)@3000", .wrongWholeHash)

        _ = try await rig.uploader.run(rig.package)
        #expect(rig.ranges(video) == [
            "bytes 0-1499/4000", "bytes 1500-2999/4000", "bytes 3000-3999/4000",
            "bytes 0-1499/4000", "bytes 1500-2999/4000", "bytes 3000-3999/4000",
        ])

        let again = try Rig()
        again.sender.script("\(video)@3000", .wrongWholeHash, .wrongWholeHash)
        await #expect(throws: ScanUploadError.refused(status: 422, message: "wrong hash", problems: [])) {
            _ = try await again.uploader.run(again.package)
        }
    }

    @Test func aBadMiddleChunkIsCutOutAgainAndSentOnceMore() async throws {
        let rig = try Rig()
        rig.sender.script("\(video)@1500", .status(422, #"{"message":"the chunk's SHA-256 is not the one sent"}"#))

        let state = try await rig.uploader.run(rig.package)

        #expect(state.isReceived)
        #expect(rig.ranges(video) == ["bytes 0-1499/4000", "bytes 1500-2999/4000", "bytes 1500-2999/4000", "bytes 3000-3999/4000"])
    }

    @Test func aMiddleChunkBadTwiceStopsWithoutUsingUpTheRestart() async throws {
        let rig = try Rig()
        let bad = #"{"message":"the chunk's SHA-256 is not the one sent"}"#
        rig.sender.script("\(video)@1500", .status(422, bad), .status(422, bad))

        await #expect(throws: ScanUploadError.self) {
            _ = try await rig.uploader.run(rig.package)
        }
        #expect(rig.ranges(video) == ["bytes 0-1499/4000", "bytes 1500-2999/4000", "bytes 1500-2999/4000"])
    }

    @Test func aResumeOffAChunkBoundaryGoesOnFromThatByte() async throws {
        let rig = try Rig()
        rig.server.hold(video, bytes: 1_000)

        _ = try await rig.uploader.run(rig.package)

        #expect(rig.ranges(video) == ["bytes 1000-2499/4000", "bytes 2500-3999/4000"])
    }

    @Test func runningTasksOfAFileEndBeforeItsByteCountIsAsked() async throws {
        let rig = try Rig()

        _ = try await rig.uploader.run(rig.package)

        #expect(rig.sender.finished.contains(video))
        #expect(!rig.sender.finished.contains("depth/d000001.png"))
    }

    @Test func everyByteHeldButNotPlacedSendsTheLastByteSoTheInstancePlacesIt() async throws {
        let rig = try Rig()
        rig.server.hold(video, bytes: 4_000)

        let state = try await rig.uploader.run(rig.package)

        #expect(state.isReceived)
        #expect(rig.ranges(video) == ["bytes 3999-3999/4000"])
    }

    @Test func aChunkWithoutAConnectionIsTriedAgainFromTheSameByte() async throws {
        let rig = try Rig()
        rig.sender.script("\(video)@1500", .noConnection)

        _ = try await rig.uploader.run(rig.package)

        #expect(rig.ranges(video) == ["bytes 0-1499/4000", "bytes 1500-2999/4000", "bytes 1500-2999/4000", "bytes 3000-3999/4000"])
    }

    @Test func everyChunkFileIsRemovedAfterwards() async throws {
        let rig = try Rig()

        _ = try await rig.uploader.run(rig.package)

        let left = try FileManager.default.subpathsOfDirectory(atPath: rig.chunks.path(percentEncoded: false))
        #expect(left.allSatisfy { !$0.hasSuffix(".chunk") && !$0.hasSuffix(".chain") })
    }

    @Test func aChunkFileHoldsExactlyItsBytes() throws {
        let package = try ScanUploadPackage.read(ScanUploadKit.package(large: 4_000))
        let file = try #require(package.files[video])
        let root = FileManager.default.temporaryDirectory.appending(path: "chunks-\(UUID().uuidString)")

        let chunk = try ScanChunkFiles.write(file, scanId: package.scanId, start: 1_000, end: 2_500, root: root)

        let whole = try Data(contentsOf: file.url)
        #expect(try Data(contentsOf: chunk.url) == whole[1_000..<2_500])
        #expect(chunk.bytes == 1_500)
        #expect(throws: ScanUploadError.self) {
            _ = try ScanChunkFiles.write(file, scanId: package.scanId, start: 3_000, end: 5_000, root: root)
        }
        ScanChunkFiles.removeAll(scanId: package.scanId, root: root)
        #expect(!FileManager.default.fileExists(atPath: chunk.url.path(percentEncoded: false)))
    }

    @Test func eachChunkIsItsOwnBackgroundTask() {
        let url = URL(string: "https://x.test/api/walls/\(UUID().uuidString)/scans/\(UUID().uuidString)/files/\(video)")!

        let first = ScanTaskKey(request: url, name: "\(video)@0")
        let second = ScanTaskKey(request: url, name: "\(video)@1500")

        #expect(first != nil && second != nil && first != second)
        #expect(ScanTaskKey(second?.text) == second)
    }
}
