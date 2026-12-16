import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// The confirmation of a scan-made model: waiting for it with a growing pause that stops, reading it, the two things that
/// can change on it, and what Looks right and Scan again send, a 409 included.
@MainActor
struct ScanProposalTests {
    private typealias F = ScanProposalFixtures
    private let paused = Recorder<Duration>()

    private func service(_ handler: @escaping StubURLProtocol.Handler) -> (HTTPWallAdminService, URL) {
        let (session, base) = StubURLProtocol.session(handler)
        let client = APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_a"), session: session)
        return (HTTPWallAdminService(client: client), base)
    }

    private func model() -> ScanProposalModel {
        let model = ScanProposalModel(wallId: F.wallId, scanId: F.scanId)
        model.pause = { [paused] wait in _ = paused.add(wait) }
        return model
    }

    /// Scan list answers in turn (the last one repeats), then the proposal and its routes.
    private func instance(
        statuses: [Int], confirm: (Int, Data) = (200, Data("{}".utf8)), discard: (Int, Data) = (204, Data())
    ) -> (HTTPWallAdminService, URL) {
        let reads = Mutex(0)
        return service { request in
            let path = request.url?.path() ?? ""
            if path.hasSuffix("/scan-mode") {
                let index = reads.withLock { count in defer { count += 1 }; return count }
                return (200, F.scanList(status: statuses[min(index, statuses.count - 1)], stage: "Processing failed: no wall"))
            }
            if path.hasSuffix("/proposed-model/confirm") {
                return confirm
            }
            if path.hasSuffix("/proposed-model/discard") {
                return discard
            }
            return path.hasSuffix("/proposed-model") ? (200, F.proposal) : (404, Data())
        }
    }

    private func proposed(confirm: (Int, Data) = (200, Data("{}".utf8))) async -> (ScanProposalModel, URL, HTTPWallAdminService) {
        let (service, base) = instance(statuses: [17], confirm: confirm)
        let model = model()
        await model.waitForProposal(service)
        return (model, base, service)
    }

    @Test func waitsWithAGrowingPauseUntilAModelIsProposedThenReadsIt() async throws {
        let (service, base) = instance(statuses: [12, 13, 13, 17])
        let model = model()
        await model.waitForProposal(service)

        #expect(model.stage == .proposed)
        #expect(paused.all == [.seconds(5), .seconds(10), .seconds(20), .seconds(40)])
        let proposal = try #require(model.proposal)
        #expect(proposal.facets.map(\.id) == ["main", "kick"] && proposal.unsure.map(\.id) == ["side", "top"])
        #expect(proposal.edges.filter { !$0.sure }.map(\.kind) == ["coverageEnd"])
        #expect(proposal.facets[0].line == "Main surface 3.10 × 2.60 m, 31° overhang")
        #expect(proposal.facets[1].line == "Kickboard 3.10 × 0.40 m, vertical")
        #expect(model.angle == 31 && model.kept.isEmpty)
        #expect(ScanPlacementWords.tipLines(model.placement).count == 2)
        let paths = StubURLProtocol.recorded(for: base).compactMap { $0.url?.path() }
        #expect(paths.last == "/api/v1/walls/\(WallPaths.id(F.wallId))/scans/\(WallPaths.id(F.scanId))/proposed-model")
    }

    @Test func waitingStopsAfterTheReadLimitWithThePauseCappedAtAMinute() async {
        let (service, base) = instance(statuses: [13])
        let model = model()
        await model.waitForProposal(service)

        #expect(model.stage == .stopped(ScanProposalModel.tookLongMessage))
        #expect(StubURLProtocol.recorded(for: base).count == ScanProposalModel.readLimit)
        #expect(paused.all.max() == ScanProposalModel.longestPause)
    }

    @Test func theFirstReadComesAfterThe5sPauseAndTheLastReadIsFollowedByNoPause() async {
        let (service, base) = instance(statuses: [13])
        let seen = Recorder<Int>()
        let model = ScanProposalModel(wallId: F.wallId, scanId: F.scanId)
        model.pause = { [paused] wait in
            _ = paused.add(wait)
            _ = seen.add(StubURLProtocol.recorded(for: base).count)
        }
        await model.waitForProposal(service)

        // One pause before each read: nothing was read at the first pause, and the last read ends the waiting at once.
        #expect(paused.all.count == ScanProposalModel.readLimit)
        #expect(paused.all.prefix(6) == [.seconds(5), .seconds(10), .seconds(20), .seconds(40), .seconds(60), .seconds(60)])
        #expect(seen.all.first == 0 && seen.all.last == ScanProposalModel.readLimit - 1)
        #expect(model.stage == .stopped(ScanProposalModel.tookLongMessage))
    }

    @Test func waitingStopsAfterThreeFailedReadsInARow() async {
        let (service, base) = service { _ in (500, Data(#"{"message":"Down for maintenance."}"#.utf8)) }
        let model = model()
        await model.waitForProposal(service)

        #expect(model.stage == .stopped("Down for maintenance."))
        #expect(StubURLProtocol.recorded(for: base).count == ScanProposalModel.failureLimit)
    }

    @Test func aFailedProcessingShowsTheInstancesWordsAndTips() async {
        let (service, _) = instance(statuses: [16])
        let model = model()
        await model.waitForProposal(service)

        #expect(model.stage == .failed("Processing failed: no wall"))
        #expect(ScanPlacementWords.tipLines(model.placement) == [
            "Film closer, 1–1.5 m from the wall, so the holds stand out.",
            "Move slowly, in steady light, with no one climbing.",
        ])
        #expect(ScanPlacementWords.warningLine(model.placement) == "Warnings: no two opposite faces of the wall confirm its size.")
    }

    @Test func onlyOfferedPiecesCanBeKeptAndTheAngleStaysWithin0To90() async {
        let (model, _, _) = await proposed()
        model.setKept("top", true)
        model.setKept("side", true)
        model.setKept("main", true)
        model.setKept("top", false)
        model.setAngle(120)

        #expect(model.kept == ["side"])
        #expect(model.confirmation == ScanModelConfirmation(angleDeg: 90, keepUnsure: ["side"]))
        model.setAngle(-4)
        #expect(model.angle == 0)
    }

    @Test func looksRightSendsExactlyTheAngleAndTheKeptPieces() async throws {
        let (model, base, service) = await proposed()
        model.setKept("top", true)
        model.setKept("side", true)
        model.setAngle(28)
        await model.confirm(service)

        #expect(model.stage == .confirmed)
        let request = try #require(StubURLProtocol.recorded(for: base).last)
        #expect(request.httpMethod == "POST" && request.url?.path().hasSuffix("/proposed-model/confirm") == true)
        let body = try #require(JSONSerialization.jsonObject(with: request.httpBody ?? Data()) as? [String: Any])
        #expect(Set(body.keys) == ["angleDeg", "keepUnsure"])
        #expect(body["angleDeg"] as? Int == 28 && body["keepUnsure"] as? [String] == ["side", "top"])
    }

    @Test func aConflictOnConfirmShowsTheInstancesWordsAndDropsTheProposal() async {
        let refusal = "Another update of this wall is open. Finish or discard it first."
        let (model, _, service) = await proposed(confirm: (409, Data(#"{"message":"\#(refusal)"}"#.utf8)))
        await model.confirm(service)

        #expect(model.stage == .conflict(refusal))
        await model.confirm(service)
        #expect(model.stage == .conflict(refusal))
    }

    @Test func anotherRefusalKeepsTheProposalWithANotice() async {
        let (model, _, service) = await proposed(confirm: (400, Data(#"{"message":"angleDeg must be from 0 to 90."}"#.utf8)))
        await model.confirm(service)

        #expect(model.stage == .proposed && model.notice == "angleDeg must be from 0 to 90.")
    }

    @Test func aProposalGoneBeforeItIsReadIsAConflict() async {
        let (service, _) = service { request in
            request.url?.path().hasSuffix("/scan-mode") == true
                ? (200, F.scanList(status: 17))
                : (409, Data(#"{"message":"This scan has no proposed 3D model waiting for confirmation."}"#.utf8))
        }
        let model = model()
        await model.waitForProposal(service)

        #expect(model.stage == .conflict("This scan has no proposed 3D model waiting for confirmation."))
    }

    @Test func scanAgainDiscardsAndTheNewWallGoesBackToTheRecorder() async throws {
        let (model, base, service) = await proposed()
        await model.discard(service)
        #expect(model.stage == .discarded)
        #expect(StubURLProtocol.recorded(for: base).last?.url?.path().hasSuffix("/proposed-model/discard") == true)

        let owner = ScanFirstOwner(instance: URL(string: "https://blocwerk.invalid")!, account: UUID())
        let memory = ScanFirstMemory.isolated()
        let started = Date(timeIntervalSince1970: 1_800_000_000)
        let wall = WallScanFirstModel(
            pending: ScanFirstPending(wallId: F.wallId, wallName: "Garage", owner: owner, recordingSince: started), memory: memory)
        wall.resume([CapturePackage(
            url: URL(filePath: "/tmp/Scans/a"), byteCount: 1, scanId: F.scanId, startedAt: started.addingTimeInterval(5),
            frameCount: 1, isComplete: true)])
        #expect(wall.step(record: nil) != .scan, "the wall starts past the recorder, with its scan picked")
        wall.scanAgain()
        #expect(wall.step(record: nil) == .scan)
        #expect(memory.pending(F.wallId, for: owner)?.recordingSince == nil)
    }

    @Test func theScanStateReadsModelProposedByNumberAndName() throws {
        let states = try JSONDecoder().decode([ScanState].self, from: Data(#"[17, "ModelProposed"]"#.utf8))
        #expect(states == [.modelProposed, .modelProposed])
        #expect(!ScanState.modelProposed.isBusy && !ScanState.modelProposed.mayStart)
    }
}
