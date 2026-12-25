import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// The wall page's lines about the first photo and the 3D scan: the route's answer, what shows of it, and the reading.
@MainActor
struct WallStandingTests {
    private let wall = UUID()
    private let scanId = UUID()
    private let nothing = (200, #"{"photo":null,"scan":null}"#)
    private let searching = (200, #"{"photo":{"text":"Finding","busy":true},"scan":null}"#)

    private final class Count {
        var value = 0
    }

    private func decoded(_ json: String) throws -> WallPageStanding {
        try DocumentDecoder.decode(WallPageStanding.self, from: Data(json.utf8))
    }

    private func scan(_ step: String, openUpdate: Bool = false, reviewWaits: Bool = false) -> ScanStanding {
        ScanStanding(step: step, text: "scan", openUpdate: openUpdate, reviewWaits: reviewWaits)
    }

    /// Answers the reads with `bodies` in turn, the last one for good; POSTs with `post`.
    private func model(_ bodies: [(Int, String)], post: (Int, String) = (204, "")) -> (WallStandingModel, URL, Count) {
        let reads = Mutex(0)
        let (session, base) = StubURLProtocol.session { request in
            guard request.httpMethod == "GET" else {
                return (post.0, Data(post.1.utf8))
            }
            let index = reads.withLock { read in
                defer { read += 1 }
                return min(read, bodies.count - 1)
            }
            return (bodies[index].0, Data(bodies[index].1.utf8))
        }
        let reloads = Count()
        let service = HTTPWallStandingService(client: APIClient(baseURL: base, session: session))
        let model = WallStandingModel(wallId: wall, service: service) { reloads.value += 1 }
        model.pause = { _ in }
        return (model, base, reloads)
    }

    @Test func theAnswerIsReadWhole() throws {
        let read = try decoded("""
            {"photo":{"text":"p","busy":true,"alert":false,"canRetry":true},"scan":{"scanId":"\(scanId)","step":"Received",
            "text":"s","busy":false,"alert":true,"canStart":true,"start":"Retry","checkModel":true,"openUpdate":true,
            "reviewWaits":true}}
            """)
        #expect(read.photo == PhotoStanding(text: "p", busy: true, canRetry: true))
        #expect(read.scan == ScanStanding(
            scanId: scanId, step: "Received", text: "s", alert: true, canStart: true, start: "Retry", checkModel: true,
            openUpdate: true, reviewWaits: true))
    }

    @Test func nullsAnUnknownStepAndMissingFieldsDoNotBreakTheRead() throws {
        #expect(try decoded(#"{"photo":null,"scan":null}"#).isEmpty)
        #expect(try decoded("{}").isEmpty)
        let read = try decoded(#"{"photo":{"text":"p"},"scan":{"text":"s","step":"SomethingNew","start":null}}"#)
        #expect(read.photo == PhotoStanding(text: "p"))
        #expect(read.scan == ScanStanding(step: "SomethingNew", text: "s"))
        #expect(read.shown(isAdmin: true, showsFailedUpdate: true) == read)
    }

    @Test func noScanLineIsSaidTwice() {
        // The scan, an admin, the banner shows a failed update, whether the line shows.
        let cases: [(ScanStanding, Bool, Bool, Bool)] = [
            (scan("ReviewWaits", reviewWaits: true), true, false, false),
            (scan("UpdateFailed", openUpdate: true), true, true, false),
            (scan("UpdateFailed", openUpdate: true), true, false, true),
            (scan("Failed"), true, true, true),
            (scan("Queued"), true, false, false),
            (scan("Processing"), true, false, false),
            (scan("Importing"), true, false, true),
            (scan("Queued"), false, false, true),
            (scan("Processing"), false, false, true),
            (scan("Importing"), false, false, true),
            (scan("ReviewWaits"), false, false, true),
        ]
        for (scan, isAdmin, failed, shows) in cases {
            let shown = WallPageStanding(scan: scan).shown(isAdmin: isAdmin, showsFailedUpdate: failed)
            #expect((shown.scan != nil) == shows, "\(scan.step ?? "") admin \(isAdmin) failed \(failed)")
        }
    }

    @Test func noPhotoLineIsSaidTwice() {
        // Busy, may retry, an admin, whether the line shows.
        let cases: [(Bool, Bool, Bool, Bool)] = [
            (true, false, true, false), (true, true, true, true), (false, false, true, true), (false, true, true, true),
            (true, false, false, true), (true, true, false, true), (false, false, false, true), (false, true, false, true),
        ]
        for (busy, canRetry, isAdmin, shows) in cases {
            let standing = WallPageStanding(photo: PhotoStanding(text: "photo", busy: busy, canRetry: canRetry))
            let shown = standing.shown(isAdmin: isAdmin, showsFailedUpdate: false)
            #expect((shown.photo != nil) == shows, "busy \(busy) retry \(canRetry) admin \(isAdmin)")
        }
    }

    @Test func itReadsAgainOnlyWhileThereIsALine() async {
        let (model, base, reloads) = model([searching, searching, nothing])
        await model.follow()
        #expect(StubURLProtocol.recorded(for: base).count == 3)
        #expect(StubURLProtocol.recorded(for: base).first?.url?.path() == "/api/v1/walls/\(WallPaths.id(wall))/standing")
        #expect(reloads.value == 1)
        let (empty, emptyBase, none) = self.model([nothing])
        await empty.follow()
        #expect(StubURLProtocol.recorded(for: emptyBase).count == 1)
        #expect(none.value == 0)
    }

    @Test func aRefusalEndsItForGood() async {
        for status in [403, 404] {
            let (model, base, reloads) = model([searching, (status, "")])
            await model.follow()
            await model.follow()
            #expect(model.isOver && model.standing == nil)
            #expect(StubURLProtocol.recorded(for: base).count == 2)
            #expect(reloads.value == 0)
        }
    }

    @Test func aFailedReadKeepsWhatIsShown() async {
        let (model, _, reloads) = model([searching, (StubURLProtocol.offline, ""), (502, "")])
        await model.refresh()
        await model.refresh()
        await model.refresh()
        #expect(model.standing?.photo?.text == "Finding")
        #expect(reloads.value == 0)
    }

    @Test func theWallIsReadAgainOncePerNews() async {
        func line(_ step: String) -> (Int, String) {
            (200, #"{"scan":{"text":"s","step":"\#(step)"}}"#)
        }
        let (model, _, reloads) = model([line("Importing"), line("ReviewWaits"), line("ReviewWaits"), nothing, nothing])
        await model.refresh()
        #expect(reloads.value == 0)
        await model.refresh()
        await model.refresh()
        #expect(reloads.value == 1)
        await model.refresh()
        await model.refresh()
        #expect(reloads.value == 2)
    }

    @Test func retryPostsAndShowsARefusalsSentence() async {
        let (model, base, _) = model([searching], post: (409, #"{"message":"No hold search is waiting on this wall."}"#))
        await model.retryPhoto()
        #expect(model.failure == "No hold search is waiting on this wall.")
        let sent = StubURLProtocol.recorded(for: base)
        #expect(sent.map(\.httpMethod) == ["POST", "GET"])
        #expect(sent.first?.url?.path() == "/api/v1/walls/\(WallPaths.id(wall))/standing/retry-photo")
        let (taken, _, _) = self.model([searching])
        await taken.retryPhoto()
        #expect(taken.failure == nil && taken.standing?.photo != nil)
    }

    @Test func nobodyIsAskedForASignedOutReaderOrAPublicWall() {
        let client = APIClient(baseURL: URL(string: "https://blocwerk.invalid")!)
        let own = HTTPWallDataSource(client: client)
        #expect(WallStandingServices.service(source: own, isSignedIn: true, client: client) != nil)
        #expect(WallStandingServices.service(source: own, isSignedIn: false, client: client) == nil)
        #expect(WallStandingServices.service(source: PublicWallDataSource(wallId: wall), isSignedIn: true, client: client) == nil)
        #expect(WallStandingServices.service(source: nil, isSignedIn: true, client: client) == nil)
    }
}
