import Foundation
import Testing
@testable import Blocwerk

/// The foreground sender sends the file from disk with the request as it was made and hands back any answer as it is.
struct ForegroundScanFileSenderTests {
    @Test func sendsTheFileWithTheRequestAndAnswersTheStatusAndBody() async throws {
        let (session, base) = StubURLProtocol.session { _ in (422, Data(#"{"message":"Wrong hash."}"#.utf8)) }
        let package = try ScanUploadPackage.read(ScanUploadKit.package())
        let file = try #require(package.files["depth/d000001.png"])
        let api = ScanUploadAPI(client: ScanUploadKit.client(session, base), wallId: ScanUploadKit.wall)
        let request = try await api.fileRequest(scanId: package.scanId, file: file)

        let answer = try await ForegroundScanFileSender(session: session).send(request, file: file) { _ in }

        #expect(answer.status == 422)
        #expect(answer.error == .refused(status: 422, message: "Wrong hash.", problems: []))
        let sent = try #require(StubURLProtocol.recorded(for: base).first)
        #expect(sent.httpMethod == "PUT")
        #expect(sent.value(forHTTPHeaderField: "X-Content-SHA256") == file.sha256)
        #expect(sent.value(forHTTPHeaderField: "Authorization") == "Bearer bwk_k")
    }

    @Test func aStoredFileHasNoError() async throws {
        let (session, base) = StubURLProtocol.session { _ in (200, Data("{}".utf8)) }
        let package = try ScanUploadPackage.read(ScanUploadKit.package())
        let file = try #require(package.files["mesh/arkit.ply"])
        let request = try await ScanUploadAPI(client: ScanUploadKit.client(session, base), wallId: ScanUploadKit.wall)
            .fileRequest(scanId: package.scanId, file: file)

        let answer = try await ForegroundScanFileSender(session: session).send(request, file: file) { _ in }

        #expect(answer.isStored && answer.error == nil)
    }

    @Test func itsSessionWaitsAMinuteOfSilenceAndFollowsTheMobileDataSwitch() {
        let off = ForegroundScanFileSender(allowsCellular: false).session.configuration
        let on = ForegroundScanFileSender(allowsCellular: true).session.configuration

        #expect(off.timeoutIntervalForRequest == 60)
        #expect(!off.allowsCellularAccess && !off.allowsExpensiveNetworkAccess)
        #expect(on.allowsCellularAccess)
        #expect(off.timeoutIntervalForResource > 60 * 60)
    }
}
