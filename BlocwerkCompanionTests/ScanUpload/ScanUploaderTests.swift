import Foundation
import Testing
@testable import Blocwerk

/// The scan upload client against an instance in memory: plan from the begin answer, files in two lanes, retries with
/// growing waits, refusals that stop, the commit, and resuming where an upload stopped.
struct ScanUploaderTests {
    private struct Rig {
        let package: ScanUploadPackage
        let server: FakeScanServer
        let sender: FakeScanFileSender
        let waits = Recorder<Duration>()
        var uploader: ScanUploader

        init(
            holding: Set<String> = [], received: Bool = false, pause: Duration = .zero, signOuts: Recorder<Bool>? = nil,
            extraMaps: Int = 0
        ) throws {
            package = try ScanUploadPackage.read(ScanUploadKit.package(extraMaps: extraMaps))
            server = FakeScanServer(package: package, holding: holding, received: received)
            sender = FakeScanFileSender(server: server, pause: pause)
            let client = ScanUploadKit.client(server.session, server.base) { _ = signOuts?.add(true) }
            uploader = ScanUploader(api: ScanUploadAPI(client: client, wallId: ScanUploadKit.wall), large: sender, small: sender)
            let waits = self.waits
            uploader.sleep = { duration in _ = waits.add(duration) }
        }

        var recordedWaits: [Duration] { waits.all }
    }

    @Test func sendsEveryFileOnceThenCommits() async throws {
        let rig = try Rig()
        let progress = Recorder<ScanUploadProgress>()

        let state = try await rig.uploader.run(rig.package) { _ = progress.add($0) }

        #expect(state.isReceived)
        #expect(Set(rig.sender.sentNames) == Set(rig.package.files.keys))
        #expect(rig.sender.sentNames.count == rig.package.files.count)
        #expect(rig.server.commits == 1)
        let last = try #require(progress.all.last)
        #expect(last.phase == .received && last.fraction == 1)
    }

    @Test func eachFileRequestCarriesTheKeyTheHashAndItsName() async throws {
        let rig = try Rig()

        _ = try await rig.uploader.run(rig.package)

        let request = try #require(rig.sender.requests.first { $0.url?.path().hasSuffix("/files/mesh/arkit.ply") == true })
        let scan = rig.package.scanId.uuidString.lowercased()
        #expect(request.httpMethod == "PUT")
        #expect(request.url?.path() == "/api/walls/\(ScanUploadKit.wall.uuidString.lowercased())/scans/\(scan)/files/mesh/arkit.ply")
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer bwk_k")
        #expect(request.value(forHTTPHeaderField: "X-Content-SHA256") == rig.package.files["mesh/arkit.ply"]?.sha256)
        #expect(request.value(forHTTPHeaderField: "Content-Type") == "application/octet-stream")
    }

    @Test func theBeginSendsTheManifestBytesAsTheyAreOnDisk() async throws {
        let rig = try Rig()

        _ = try await rig.uploader.run(rig.package)

        let begin = try #require(StubURLProtocol.recorded(for: rig.server.base).first)
        #expect(begin.httpMethod == "POST")
        #expect(begin.httpBody == rig.package.manifest)
        #expect(begin.value(forHTTPHeaderField: "Content-Type") == "application/json")
    }

    @Test func resumesWithOnlyTheFilesTheInstanceMisses() async throws {
        let rig = try Rig(holding: ["video/seg0-000.mov", "depth/d000001.png"])

        _ = try await rig.uploader.run(rig.package)

        #expect(!rig.sender.sentNames.contains("video/seg0-000.mov"))
        #expect(!rig.sender.sentNames.contains("depth/d000001.png"))
        #expect(rig.sender.sentNames.count == rig.package.files.count - 2)
    }

    @Test func aScanAlreadyReceivedIsNeitherSentNorCommittedAgain() async throws {
        let rig = try Rig(received: true)

        let state = try await rig.uploader.run(rig.package)

        #expect(state.isReceived)
        #expect(rig.sender.requests.isEmpty)
        #expect(rig.server.commits == 0)
    }

    @Test func noConnectionAndABusyInstanceAreTriedAgainAfterGrowingWaits() async throws {
        let rig = try Rig()
        rig.sender.script("mesh/arkit.ply", .noConnection, .status(503), .status(429, retryAfter: 7))

        let state = try await rig.uploader.run(rig.package)

        #expect(state.isReceived)
        #expect(rig.recordedWaits == [.seconds(2), .seconds(4), .seconds(7)])
        #expect(rig.sender.sentNames.filter { $0 == "mesh/arkit.ply" }.count == 4)
    }

    @Test func aBusyBeginIsTriedAgainToo() async throws {
        let rig = try Rig()
        rig.server.answerBegin(502, "")

        let state = try await rig.uploader.run(rig.package)

        #expect(state.isReceived)
        #expect(rig.recordedWaits == [.seconds(2)])
    }

    @Test func aRefusedBeginStopsWithTheInstancesSentence() async throws {
        let rig = try Rig()
        rig.server.answerBegin(409, #"{"message":"This wall holds 3 scans waiting for processing.","problems":[]}"#)

        await #expect(throws: ScanUploadError.refused(status: 409, message: "This wall holds 3 scans waiting for processing.", problems: [])) {
            _ = try await rig.uploader.run(rig.package)
        }
        #expect(rig.sender.requests.isEmpty)
        #expect(rig.recordedWaits.isEmpty)
    }

    @Test func aFileTooLargeStopsTheUploadWithoutACommit() async throws {
        // Both lanes stopping is shown by aRefusedLargeFileStopsTheSmallLaneToo.
        let rig = try Rig()
        rig.sender.script("video/seg0-001.mov", .status(413, #"{"message":"video/seg0-001.mov is larger than the manifest's 4000 bytes."}"#))

        await #expect(throws: ScanUploadError.refused(status: 413, message: "video/seg0-001.mov is larger than the manifest's 4000 bytes.", problems: [])) {
            _ = try await rig.uploader.run(rig.package)
        }
        #expect(rig.server.commits == 0)
    }

    @Test func aLostSignInStopsAndSignsOut() async throws {
        let signOuts = Recorder<Bool>()
        let rig = try Rig(signOuts: signOuts)
        rig.sender.script("mesh/arkit.ply", .status(401))

        await #expect(throws: ScanUploadError.signedOut) {
            _ = try await rig.uploader.run(rig.package)
        }
        #expect(!signOuts.all.isEmpty)
        #expect(rig.recordedWaits.isEmpty)
    }

    @Test func aCommitThatFindsAFileMissingSendsItInTheNextRound() async throws {
        let rig = try Rig(holding: Set(ScanUploadKit.names + ["raw/imu-gyro.csv"]))
        rig.server.answerCommit(409, #"{"message":"Files are missing.","problems":["depth/d000002.png"]}"#, losing: "depth/d000002.png")

        let state = try await rig.uploader.run(rig.package)

        #expect(state.isReceived)
        #expect(rig.sender.sentNames == ["depth/d000002.png"])
        #expect(rig.server.commits == 2)
    }

    @Test func largeFilesGoTwoAtATimeAndSmallOnesEight() async throws {
        var rig = try Rig(pause: .milliseconds(50), extraMaps: 12)
        let large = FakeScanFileSender(server: rig.server, pause: .milliseconds(50))
        rig.uploader = ScanUploader(api: rig.uploader.api, large: large, small: rig.sender)

        _ = try await rig.uploader.run(rig.package)

        #expect(large.mostAtOnce == 2)
        #expect(Set(large.sentNames) == ["video/seg0-000.mov", "video/seg0-001.mov", "mesh/arkit.ply"])
        #expect(rig.sender.mostAtOnce == 8)
        #expect(rig.sender.sentNames.count == 17)
        #expect(rig.sender.sentNames.allSatisfy { !$0.hasPrefix("video/") })
    }

    @Test func aRefusedLargeFileStopsTheSmallLaneToo() async throws {
        var rig = try Rig(pause: .milliseconds(40), extraMaps: 40)
        let large = FakeScanFileSender(server: rig.server)
        large.script("video/seg0-000.mov", .status(413, #"{"message":"Too large."}"#))
        large.script("video/seg0-001.mov", .status(413, #"{"message":"Too large."}"#))
        rig.uploader = ScanUploader(api: rig.uploader.api, large: large, small: rig.sender)

        await #expect(throws: ScanUploadError.refused(status: 413, message: "Too large.", problems: [])) {
            _ = try await rig.uploader.run(rig.package)
        }
        #expect(rig.sender.sentNames.count < 20)
    }

    @Test func aFileWhoseTriesRunOutAfterAboutFifteenMinutesStopsTheUploadAsOffline() async throws {
        let rig = try Rig()
        for _ in 0..<20 {
            rig.sender.script("mesh/arkit.ply", .noConnection)
        }

        await #expect(throws: ScanUploadError.offline) {
            _ = try await rig.uploader.run(rig.package)
        }
        let waits = rig.recordedWaits
        #expect(waits.count == 19)
        #expect(Array(waits.prefix(6)) == [.seconds(2), .seconds(4), .seconds(8), .seconds(16), .seconds(32), .seconds(60)])
        #expect(waits.reduce(.zero, +) == .seconds(902))
        #expect(rig.server.commits == 0)
    }

    @Test func aCertificateErrorIsNotTriedAgain() async throws {
        let rig = try Rig()
        rig.sender.script("mesh/arkit.ply", .error(URLError(.serverCertificateUntrusted)))

        await #expect(throws: ScanUploadError.insecure) {
            _ = try await rig.uploader.run(rig.package)
        }
        #expect(rig.recordedWaits.isEmpty)
    }

    @Test func afterARetryThatWorksTheProgressIsNoLongerWaiting() async throws {
        let rig = try Rig()
        rig.sender.script("mesh/arkit.ply", .noConnection)
        let progress = Recorder<ScanUploadProgress>()

        _ = try await rig.uploader.run(rig.package) { _ = progress.add($0) }

        let phases = progress.all.sorted { $0.sequence < $1.sequence }.map(\.phase)
        let waited = try #require(phases.firstIndex(of: .waiting(.offline)))
        #expect(phases[(waited + 1)...].contains(.sending))
        #expect(phases.last == .received)
    }

    @Test func severalFilesRefusedWithA401SignOutOnce() async throws {
        let signOuts = Recorder<Bool>()
        var rig = try Rig(signOuts: signOuts)
        rig.uploader.largeLimit = 3
        for name in ["mesh/arkit.ply", "video/seg0-000.mov", "video/seg0-001.mov"] {
            rig.sender.script(name, .status(401))
        }

        await #expect(throws: ScanUploadError.signedOut) {
            _ = try await rig.uploader.run(rig.package)
        }
        #expect(signOuts.all.count == 1)
    }

    @Test func anInstanceThatNeverHoldsAFileEndsAfterTheLastRound() async throws {
        let rig = try Rig()
        rig.sender.script("depth/d000001.png", .status(200), .status(200), .status(200), .status(200))

        await #expect(throws: ScanUploadError.package("The instance still misses files after every file was sent.")) {
            _ = try await rig.uploader.run(rig.package)
        }
        #expect(rig.server.begins == 4)
        #expect(rig.server.commits == 0)
    }

    @Test func cancellingStopsTheUpload() async throws {
        let rig = try Rig(pause: .seconds(5))
        let uploader = rig.uploader
        let package = rig.package
        let run = Task { try await uploader.run(package) }

        try await Task.sleep(for: .milliseconds(200))
        run.cancel()

        await #expect(throws: CancellationError.self) {
            _ = try await run.value
        }
        #expect(rig.server.commits == 0)
    }
}
