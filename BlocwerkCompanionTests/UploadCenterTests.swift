import Foundation
import Synchronization
import Testing
import UIKit
@testable import Blocwerk

@MainActor
struct UploadCenterTests {
    private func center(
        _ transport: FakeUploadTransport = FakeUploadTransport(), store: MemoryUploadStore = MemoryUploadStore(),
        outcomes: UploadOutcomeStore = UploadTestKit.outcomeStore()
    ) -> UploadCenter {
        UploadTestKit.center(transport, store: store, outcomes: outcomes)
    }

    @Test func aJobStartsReportsProgressAndIsStored() async throws {
        let transport = FakeUploadTransport()
        let center = center(transport)
        let job = try UploadTestKit.job()
        await center.enqueue(job, client: UploadTestKit.client())
        #expect(transport.started == [job.id])
        #expect(center.jobs.first?.state == .uploading)
        center.handle(.progress(jobId: job.id, fraction: 0.42))
        #expect(center.jobs.first?.progress == 0.42)
        center.handle(.finished(.answer(job.id, status: 200)))
        #expect(center.jobs.first?.state == .done)
        #expect(center.storedCount == 1)
        #expect(!FileManager.default.fileExists(atPath: job.bodyFile.path(percentEncoded: false)))
    }

    @Test func aRefusedUploadSaysWhyAndAQuotaCannotBeRetried() async throws {
        let center = center()
        let job = try UploadTestKit.job(video: true)
        await center.enqueue(job, client: UploadTestKit.client())
        let quota = Data(#"{"message":"Quota used: 10 GB of 10 GB.","permanent":true}"#.utf8)
        center.handle(.finished(.answer(job.id, status: 409, body: quota)))
        #expect(center.jobs.first?.state == .failed(message: "Quota used: 10 GB of 10 GB.", permanent: true))
        #expect(center.jobs.first?.canRetry == false)
        #expect(center.storedCount == 0)
    }

    @Test func aTermsRefusalKeepsTheClipAsksForTheRulesAndCanBeRetried() async throws {
        let transport = FakeUploadTransport()
        let center = center(transport)
        var asked: [String] = []
        center.onTermsRequired = { asked.append($0.instance) }
        let job = try UploadTestKit.job(video: true)
        await center.enqueue(job, client: UploadTestKit.client())
        let body = Data(#"{"message":"Agree to the community rules to post.","code":"terms-not-accepted"}"#.utf8)
        center.handle(.finished(.answer(job.id, status: 403, body: body)))
        #expect(asked == [job.instance])
        #expect(center.jobs.first?.state == UploadError.needsTerms)
        #expect(center.jobs.first?.canRetry == true)
        await center.retry(job.id, client: UploadTestKit.client())
        #expect(transport.started == [job.id, job.id])
    }

    @Test func aRetryKeepsTheReplayKey() async throws {
        let transport = FakeUploadTransport()
        let center = center(transport)
        let job = try UploadTestKit.job()
        await center.enqueue(job, client: UploadTestKit.client())
        center.handle(.finished(.answer(job.id, status: 500)))
        #expect(center.jobs.first?.canRetry == true)
        await center.retry(job.id, client: UploadTestKit.client())
        #expect(transport.started == [job.id, job.id])
        #expect(transport.requests.map { $0.request.url?.query() }.allSatisfy { $0 == "clientRequestId=\(job.id.uuidString.lowercased())" })
        #expect(center.jobs.first?.state == .uploading)
    }

    @Test func aConnectionFailureCanBeRetried() async throws {
        let center = center()
        let job = try UploadTestKit.job()
        await center.enqueue(job, client: UploadTestKit.client())
        center.handle(.finished(.answer(job.id)))
        #expect(center.jobs.first?.canRetry == true)
    }

    @Test func cancellingStopsTheTransportAndTheLateAnswerChangesNothing() async throws {
        let transport = FakeUploadTransport()
        let center = center(transport)
        let job = try UploadTestKit.job()
        await center.enqueue(job, client: UploadTestKit.client())
        center.cancel(job.id)
        #expect(transport.cancelled == [job.id])
        #expect(center.jobs.first?.state == .failed(message: "Cancelled.", permanent: true))
        center.handle(.finished(.answer(job.id, cancelled: true)))
        #expect(center.jobs.first?.state == .failed(message: "Cancelled.", permanent: true))
        center.dismiss(job.id)
        #expect(center.jobs.isEmpty)
        #expect(!FileManager.default.fileExists(atPath: job.bodyFile.path(percentEncoded: false)))
    }

    @Test func anActiveJobCannotBeDismissed() async throws {
        let center = center()
        let job = try UploadTestKit.job()
        await center.enqueue(job, client: UploadTestKit.client())
        center.dismiss(job.id)
        #expect(center.jobs.count == 1)
    }

    @Test func jobsSurviveALaunchAndAnInterruptedOneCanBeTriedAgain() async throws {
        let store = MemoryUploadStore()
        let transport = FakeUploadTransport()
        let outcomes = UploadTestKit.outcomeStore()
        let first = center(transport, store: store, outcomes: outcomes)
        let sending = try UploadTestKit.job(video: true)
        let interrupted = try UploadTestKit.job()
        await first.enqueue(sending, client: UploadTestKit.client())
        await first.enqueue(interrupted, client: UploadTestKit.client())

        let second = UploadTestKit.center(transport, store: store, outcomes: outcomes)
        #expect(second.jobs.count == 2)
        transport.setRunning([sending.id])
        await second.reconcile()
        #expect(second.jobs.first { $0.id == sending.id }?.state == .uploading)
        #expect(second.jobs.first { $0.id == interrupted.id }?.state == .failed(message: "The upload was interrupted. Try again.", permanent: false))
        // The system reports the end of the one it kept sending.
        second.handle(.finished(.answer(sending.id, status: 201)))
        #expect(second.jobs.first { $0.id == sending.id }?.state == .done)
        #expect(store.load().allSatisfy { $0.state != .done })
    }

    @Test func listsTheJobsOfAWallOrABoulder() async throws {
        let center = center()
        await center.enqueue(try UploadTestKit.job(), client: UploadTestKit.client())
        await center.enqueue(try UploadTestKit.job(video: true), client: UploadTestKit.client())
        #expect(center.jobs(wallId: UploadTestKit.wall, reader: UploadTestKit.reader).count == 2)
        #expect(center.jobs(wallId: UploadTestKit.wall, boulderId: UploadTestKit.boulder, reader: UploadTestKit.reader).count == 1)
        #expect(center.jobs(wallId: UUID(), reader: UploadTestKit.reader).isEmpty)
        #expect(center.jobs(wallId: UploadTestKit.wall, boulderId: UUID(), reader: UploadTestKit.reader).isEmpty)
    }

    @Test func aLateSuccessReportedWhileTheAppWasAwayIsNeverMarkedInterrupted() async throws {
        let store = MemoryUploadStore()
        let transport = FakeUploadTransport()
        let outcomes = UploadTestKit.outcomeStore()
        let first = center(transport, store: store, outcomes: outcomes)
        let job = try UploadTestKit.job(video: true)
        await first.enqueue(job, client: UploadTestKit.client())
        // The delegate wrote the outcome to disk, then the app was ended before the center heard of it.
        outcomes.add(.answer(job.id, status: 200))
        let second = center(transport, store: store, outcomes: outcomes)
        transport.setRunning([])
        await second.reconcile()
        #expect(second.jobs.first?.state == .done)
        #expect(second.storedCount == 1)
        #expect(outcomes.all().isEmpty)
    }

    @Test func aStoredFailureIsAppliedAtLaunchToo() async throws {
        let store = MemoryUploadStore()
        let outcomes = UploadTestKit.outcomeStore()
        let first = center(store: store, outcomes: outcomes)
        let job = try UploadTestKit.job(video: true)
        await first.enqueue(job, client: UploadTestKit.client())
        outcomes.add(.answer(job.id, status: 409, body: Data(#"{"message":"Quota used.","permanent":true}"#.utf8)))
        let second = center(store: store, outcomes: outcomes)
        await second.reconcile()
        #expect(second.jobs.first?.state == .failed(message: "Quota used.", permanent: true))
    }

    @Test func anAnswerFromAnotherAddressIsNeverAStoredUpload() async throws {
        let center = center()
        let job = try UploadTestKit.job()
        await center.enqueue(job, client: UploadTestKit.client())
        center.handle(.finished(.answer(job.id, status: 200, offOrigin: true)))
        #expect(center.jobs.first?.state == UploadError.redirected)
        #expect(center.storedCount == 0)
        #expect(center.jobs.first?.canRetry == false)
    }

    @Test func aJobRunsOnlyOnItsOwnInstance() async throws {
        let transport = FakeUploadTransport()
        let center = center(transport)
        let job = try UploadTestKit.job(instance: WallCaches.partition(for: URL(string: "https://other.test")!))
        await center.enqueue(job, client: UploadTestKit.client())
        center.handle(.finished(.answer(job.id, status: 500)))
        await center.retry(job.id, client: UploadTestKit.client())
        #expect(center.jobs.first?.canRetry == true)
        #expect(transport.started == [job.id])  // the enqueue only; the retry on the wrong instance did not start
        await center.retry(job.id, client: UploadTestKit.client("https://other.test"))
        #expect(transport.started == [job.id, job.id])
        let active = WallCaches.partition(for: URL(string: "https://x.test")!)
        #expect(center.jobs(wallId: UploadTestKit.wall, instance: active, reader: UploadTestKit.reader).isEmpty)
    }

    @Test func aJobStoresItsFileByNameNotByPath() throws {
        let job = try UploadTestKit.job()
        let json = String(decoding: try JSONEncoder().encode(job), as: UTF8.self)
        #expect(json.contains(job.bodyFile.lastPathComponent))
        #expect(!json.contains("/Users/") && !json.contains("Application Support") && !json.contains("file://"))
        #expect(job.bodyFile == UploadFiles.file(named: job.bodyFileName))
        let decoded = try JSONDecoder().decode(UploadJob.self, from: JSONEncoder().encode(job))
        #expect(decoded.bodyFile == job.bodyFile)
    }

    @Test func theUploadsFolderIsNeverBackedUpAndOrphansAreSwept() throws {
        let values = try UploadFiles.directory.resourceValues(forKeys: [.isExcludedFromBackupKey])
        #expect(values.isExcludedFromBackup == true)
        let kept = try UploadTestKit.job()
        let orphan = UploadFiles.directory.appending(path: "orphan-\(UUID().uuidString).mov")
        try Data([1]).write(to: orphan)
        UploadFiles.sweep(keeping: [kept.bodyFileName])
        #expect(FileManager.default.fileExists(atPath: kept.bodyFile.path(percentEncoded: false)))
        #expect(!FileManager.default.fileExists(atPath: orphan.path(percentEncoded: false)))
        UploadFiles.remove(kept.bodyFile)
    }

    @Test func outcomesSurviveInTheirFile() {
        let store = UploadTestKit.outcomeStore()
        let id = UUID()
        store.add(.answer(id, status: 201))
        store.add(.answer(id, status: 500))
        #expect(store.all().map(\.status) == [500])
        store.remove(id)
        #expect(store.all().isEmpty)
    }
}
