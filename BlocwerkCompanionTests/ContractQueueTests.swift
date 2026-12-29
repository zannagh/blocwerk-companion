import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// What waits on the device survives an instance that refuses this app's version, and the reader is told why.
@MainActor
struct ContractQueueTests {
    private let refusal = Data(#"{"code":"client-update-required","permanent":false}"#.utf8)

    @Test func theMarkQueueHoldsEverythingWithoutATimer() async {
        let writer = ScriptedMarkWriter([.needsUpdate])
        let queue = MarkQueue(writer: writer, file: nil)
        let waits = Mutex(0)
        queue.wait = { _ in waits.withLock { $0 += 1 } }
        queue.signIn(MarkReader(accountId: UUID()))
        let first = QueuedMark(wallId: UUID(), boulderId: UUID(), action: .setFavorite(true))
        queue.add(first)
        await queue.settle()

        #expect(queue.entries.map(\.id) == [first.id])
        #expect(queue.isHeldForUpdate)
        #expect(queue.refusals.isEmpty)
        #expect(waits.withLock { $0 } == 0)
        #expect(writer.sent.withLock { $0.count } == 1)

        // Once the instance takes it again, the next send lets everything go.
        queue.flush()
        await queue.settle()
        #expect(queue.entries.isEmpty)
        #expect(!queue.isHeldForUpdate)
    }

    @Test func thePillSaysWhatTheMarksWaitFor() {
        let held = SyncSummary.make(from: SyncSnapshot(pending: 2, needsUpdate: true))

        #expect(held?.label == "Update to sync · 2")
    }

    @Test func savedWallsStayReadableWhenTheAppIsTooOld() async throws {
        let refused = Mutex(false)
        let body = refusal
        let (session, base) = StubURLProtocol.session { _ in
            refused.withLock { $0 } ? (426, body) : (200, Data("[]".utf8))
        }
        let store = ShaFileStore(folder: FileManager.default.temporaryDirectory.appending(path: UUID().uuidString))
        let source = HTTPWallDataSource(client: APIClient(baseURL: base, session: session), store: store)
        _ = try await source.wallList()
        refused.withLock { $0 = true }

        let list = try await source.wallList()

        #expect(list.walls.isEmpty)
        #expect(list.savedAt != nil)
    }

    @Test func theRulesSheetWaitsForTheUpdateScreen() {
        #expect(!TermsGate.mayPresent(linkIsOpen: false, appleOfferIsOpen: false, updateIsDue: true))
        #expect(TermsGate.mayPresent(linkIsOpen: false, appleOfferIsOpen: false, updateIsDue: false))
    }

    @Test func aClipSentByAnOlderAppSaysSoAndCanBeRetried() async throws {
        let center = UploadTestKit.center(FakeUploadTransport(), store: MemoryUploadStore(), outcomes: UploadTestKit.outcomeStore())
        let job = try UploadTestKit.job(video: true)
        await center.enqueue(job, client: UploadTestKit.client())
        var outcome = UploadOutcome.answer(job.id)
        outcome.wasSentByOlderApp = true

        center.handle(.finished(outcome))

        #expect(center.jobs.first?.state == UploadError.sentByOlderApp)
        #expect(center.jobs.first?.canRetry == true)
    }

    @Test func theStoreLinkOpensThisAppsPage() {
        #expect(UpdateRequiredView.appStoreID == "6840049317")
        #expect(UpdateRequiredView.storeURL.absoluteString == "itms-apps://apps.apple.com/app/id6840049317")
    }

    @Test func aBackgroundTaskOfAnotherBuildIsRecognised() {
        var request = URLRequest(url: URL(string: "https://x.test")!)
        #expect(!AppContract.isFromAnotherBuild(request))
        request.identifyApp()
        #expect(!AppContract.isFromAnotherBuild(request))
        request.setValue("ios/0.1 (contract 0.9.0)", forHTTPHeaderField: AppContract.headerName)
        #expect(AppContract.isFromAnotherBuild(request))
    }
}
