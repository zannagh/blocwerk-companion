import Foundation
import Synchronization
import Testing
import UIKit
@testable import Blocwerk

final class FakeUploadTransport: UploadTransport, @unchecked Sendable {
    private let state = Mutex<(started: [UUID], requests: [UploadRequestRecord], cancelled: [UUID], running: Set<UUID>, handler: (@Sendable (UploadEvent) -> Void)?)>(([], [], [], [], nil))

    var started: [UUID] { state.withLock { $0.started } }
    var requests: [UploadRequestRecord] { state.withLock { $0.requests } }
    var cancelled: [UUID] { state.withLock { $0.cancelled } }

    func setHandler(_ handler: @escaping @Sendable (UploadEvent) -> Void) {
        state.withLock { $0.handler = handler }
    }

    func start(jobId: UUID, request: URLRequest, bodyFile: URL) {
        state.withLock {
            $0.started.append(jobId)
            $0.requests.append(UploadRequestRecord(request: request, bodyFile: bodyFile))
            $0.running.insert(jobId)
        }
    }

    func cancel(jobId: UUID) {
        state.withLock { $0.cancelled.append(jobId) }
    }

    func runningJobs() async -> Set<UUID> {
        state.withLock { $0.running }
    }

    func setRunning(_ ids: Set<UUID>) {
        state.withLock { $0.running = ids }
    }
}

struct UploadRequestRecord: @unchecked Sendable {
    let request: URLRequest
    let bodyFile: URL
}

final class MemoryUploadStore: UploadStore, @unchecked Sendable {
    private let saved = Mutex<[UploadJob]>([])
    func load() -> [UploadJob] { saved.withLock { $0 } }
    func save(_ jobs: [UploadJob]) { saved.withLock { $0 = jobs } }
}

@MainActor
struct UploadTests {
    private let wall = UUID(uuidString: "5C97D764-DE30-4729-876A-057113711C6A")!
    private let boulder = UUID(uuidString: "745CF9E7-78CD-40B7-BC70-6CE9F2E76E8E")!

    private func client() -> APIClient {
        APIClient(baseURL: URL(string: "https://x.test")!, authorizer: BearerAuthorizer(key: "bwk_k"))
    }

    private func job(video: Bool = false, bytes: Int64 = 1_000) throws -> UploadJob {
        let file = UploadFiles.newBodyFile()
        try Data(repeating: 7, count: 16).write(to: file)
        return UploadJob(
            id: UUID(), target: video ? .betaVideo(wallId: wall, boulderId: boulder) : .wallPhoto(wallId: wall), instance: "i",
            title: "Clip", bodyFile: file, boundary: "bwk-b", byteCount: bytes, createdAt: .now)
    }

    // MARK: Body and request

    @Test func theBodyIsMultipartWithEveryPartAndTheFileStreamed() throws {
        let source = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let payload = Data((0..<3_000_000).map { UInt8($0 % 251) })
        try payload.write(to: source)
        let body = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let size = try MultipartBody.write([
            .file(name: "file", fileName: "a \"quoted\"\nname.mov", contentType: "video/quicktime", source: source),
            .data(name: "thumbnail", fileName: "t.jpg", contentType: "image/jpeg", bytes: Data([1, 2, 3])),
            .data(name: "fileName", fileName: nil, contentType: nil, bytes: Data("a.mov".utf8)),
        ], boundary: "B", to: body)
        let written = try Data(contentsOf: body)
        #expect(Int64(written.count) == size)
        let text = String(decoding: written.prefix(220), as: UTF8.self)
        #expect(text.hasPrefix("--B\r\nContent-Disposition: form-data; name=\"file\"; filename=\"a %22quoted%22name.mov\"\r\nContent-Type: video/quicktime\r\n\r\n"))
        #expect(written.range(of: payload) != nil)
        #expect(written.suffix(7) == Data("--B--\r\n".utf8))
        let tail = String(decoding: written.suffix(260), as: UTF8.self)
        #expect(tail.contains("name=\"thumbnail\"; filename=\"t.jpg\""))
        #expect(tail.contains("name=\"fileName\"\r\n\r\na.mov\r\n"))
    }

    @Test func theRequestCarriesTheReplayKeyTheBoundaryAndTheKey() async throws {
        let job = try job(video: true)
        let request = try await UploadRequestFactory.make(for: job, client: client())
        #expect(request.httpMethod == "POST")
        #expect(request.url?.path() == "/api/v1/walls/\(wall.uuidString.lowercased())/boulders/\(boulder.uuidString.lowercased())/beta-videos")
        #expect(request.url?.query() == "clientRequestId=\(job.id.uuidString.lowercased())")
        #expect(request.value(forHTTPHeaderField: "Content-Type") == "multipart/form-data; boundary=bwk-b")
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer bwk_k")
        #expect(request.timeoutInterval == 1_800)
        let photo = try await UploadRequestFactory.make(for: try self.job(), client: client())
        #expect(photo.url?.path() == "/api/v1/walls/\(wall.uuidString.lowercased())/gallery")
    }

    // MARK: Answers

    @Test func everyAnswerHasItsOwnSentence() {
        func state(_ status: Int, _ body: String? = nil, video: Bool = true, after: Int? = nil) -> UploadState {
            UploadError.state(status: status, body: body.map { Data($0.utf8) }, retryAfter: after, isVideo: video)
        }
        #expect(state(409, #"{"message":"Beta video quota reached: 9.8 GB of 10 GB used in the last 30 days.","permanent":true}"#)
            == .failed(message: "Beta video quota reached: 9.8 GB of 10 GB used in the last 30 days.", permanent: true))
        #expect(state(409, #"{"message":"in progress","permanent":false}"#)
            == .failed(message: "This upload is still being received. Try again in a few minutes.", permanent: false))
        #expect(state(413) == .failed(message: "This clip is over 1 GiB. Trim or compress it and add it again.", permanent: true))
        #expect(state(413, video: false) == .failed(message: "This photo is over 20 MB.", permanent: true))
        #expect(state(415, video: false) == .failed(message: "Only JPEG, PNG or WebP photos can be added.", permanent: true))
        #expect(state(403, video: false) == .failed(message: "Only the wall's admins can add photos.", permanent: true))
        #expect(state(404) == .failed(message: "This wall or boulder is not available to you.", permanent: true))
        #expect(state(401) == .failed(message: "You were signed out. Sign in and try again; the file is kept.", permanent: false))
        #expect(state(429, after: 30) == .failed(message: "Too many uploads. Try again in 30 seconds.", permanent: false))
        #expect(state(400, #"{"message":"Only video files can be uploaded as beta.","permanent":true}"#)
            == .failed(message: "Only video files can be uploaded as beta.", permanent: true))
        #expect(state(500) == .failed(message: "The upload did not go through. Check your connection and try again.", permanent: false))
    }

    // MARK: The center

    private func center(_ transport: FakeUploadTransport = FakeUploadTransport(), store: MemoryUploadStore = MemoryUploadStore()) -> UploadCenter {
        UploadCenter(transport: transport, store: store)
    }

    @Test func aJobStartsReportsProgressAndIsStored() async throws {
        let transport = FakeUploadTransport()
        let center = center(transport)
        let job = try job()
        await center.enqueue(job, client: client())
        #expect(transport.started == [job.id])
        #expect(center.jobs.first?.state == .uploading)
        center.handle(.progress(jobId: job.id, fraction: 0.42))
        #expect(center.jobs.first?.progress == 0.42)
        center.handle(.finished(jobId: job.id, status: 200, body: nil, retryAfter: nil, error: nil))
        #expect(center.jobs.first?.state == .done)
        #expect(center.storedCount == 1)
        #expect(!FileManager.default.fileExists(atPath: job.bodyFile.path(percentEncoded: false)))
    }

    @Test func aRefusedUploadSaysWhyAndAQuotaCannotBeRetried() async throws {
        let center = center()
        let job = try job(video: true)
        await center.enqueue(job, client: client())
        let quota = Data(#"{"message":"Quota used: 10 GB of 10 GB.","permanent":true}"#.utf8)
        center.handle(.finished(jobId: job.id, status: 409, body: quota, retryAfter: nil, error: nil))
        #expect(center.jobs.first?.state == .failed(message: "Quota used: 10 GB of 10 GB.", permanent: true))
        #expect(center.jobs.first?.canRetry == false)
        #expect(center.storedCount == 0)
    }

    @Test func aRetryKeepsTheReplayKey() async throws {
        let transport = FakeUploadTransport()
        let center = center(transport)
        let job = try job()
        await center.enqueue(job, client: client())
        center.handle(.finished(jobId: job.id, status: 500, body: nil, retryAfter: nil, error: nil))
        #expect(center.jobs.first?.canRetry == true)
        await center.retry(job.id, client: client())
        #expect(transport.started == [job.id, job.id])
        #expect(transport.requests.map { $0.request.url?.query() }.allSatisfy { $0 == "clientRequestId=\(job.id.uuidString.lowercased())" })
        #expect(center.jobs.first?.state == .uploading)
    }

    @Test func aConnectionFailureCanBeRetried() async throws {
        let center = center()
        let job = try job()
        await center.enqueue(job, client: client())
        center.handle(.finished(jobId: job.id, status: nil, body: nil, retryAfter: nil, error: URLError(.notConnectedToInternet)))
        #expect(center.jobs.first?.canRetry == true)
    }

    @Test func cancellingStopsTheTransportAndTheLateAnswerChangesNothing() async throws {
        let transport = FakeUploadTransport()
        let center = center(transport)
        let job = try job()
        await center.enqueue(job, client: client())
        center.cancel(job.id)
        #expect(transport.cancelled == [job.id])
        #expect(center.jobs.first?.state == .failed(message: "Cancelled.", permanent: true))
        center.handle(.finished(jobId: job.id, status: nil, body: nil, retryAfter: nil, error: URLError(.cancelled)))
        #expect(center.jobs.first?.state == .failed(message: "Cancelled.", permanent: true))
        center.dismiss(job.id)
        #expect(center.jobs.isEmpty)
        #expect(!FileManager.default.fileExists(atPath: job.bodyFile.path(percentEncoded: false)))
    }

    @Test func anActiveJobCannotBeDismissed() async throws {
        let center = center()
        let job = try job()
        await center.enqueue(job, client: client())
        center.dismiss(job.id)
        #expect(center.jobs.count == 1)
    }

    @Test func jobsSurviveALaunchAndAnInterruptedOneCanBeTriedAgain() async throws {
        let store = MemoryUploadStore()
        let transport = FakeUploadTransport()
        let first = center(transport, store: store)
        let sending = try job(video: true)
        let interrupted = try job()
        await first.enqueue(sending, client: client())
        await first.enqueue(interrupted, client: client())

        let second = UploadCenter(transport: transport, store: store)
        #expect(second.jobs.count == 2)
        transport.setRunning([sending.id])
        await second.reconcile()
        #expect(second.jobs.first { $0.id == sending.id }?.state == .uploading)
        #expect(second.jobs.first { $0.id == interrupted.id }?.state == .failed(message: "The upload was interrupted. Try again.", permanent: false))
        // The system reports the end of the one it kept sending.
        second.handle(.finished(jobId: sending.id, status: 201, body: nil, retryAfter: nil, error: nil))
        #expect(second.jobs.first { $0.id == sending.id }?.state == .done)
        #expect(store.load().allSatisfy { $0.state != .done })
    }

    @Test func listsTheJobsOfAWallOrABoulder() async throws {
        let center = center()
        await center.enqueue(try job(), client: client())
        await center.enqueue(try job(video: true), client: client())
        #expect(center.jobs(wallId: wall).count == 2)
        #expect(center.jobs(wallId: wall, boulderId: boulder).count == 1)
        #expect(center.jobs(wallId: UUID()).isEmpty)
        #expect(center.jobs(wallId: wall, boulderId: UUID()).isEmpty)
    }

    // MARK: Preparing

    @Test func aLibraryPhotoBecomesAJpegPartForTheGallery() throws {
        let image = UIGraphicsImageRenderer(size: CGSize(width: 6_000, height: 4_000)).image { context in
            UIColor.blue.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 6_000, height: 4_000))
        }
        let job = try UploadPreparer.photo(try #require(image.pngData()), wallId: wall, instance: "i")
        let body = try Data(contentsOf: job.bodyFile)
        #expect(body.range(of: Data("filename=\"photo.jpg\"\r\nContent-Type: image/jpeg".utf8)) != nil)
        #expect(job.byteCount == Int64(body.count))
        #expect(job.byteCount < UploadLimits.maxPhotoBytes)
        #expect(job.target == .wallPhoto(wallId: wall))
        UploadFiles.remove(job.bodyFile)
        #expect(throws: UploadPrepareError.notAnImage) { _ = try UploadPreparer.photo(Data([1, 2, 3]), wallId: wall, instance: "i") }
    }

    @Test func aPhotoIsScaledToTheLongSideLimit() throws {
        let image = UIGraphicsImageRenderer(size: CGSize(width: 8_000, height: 2_000)).image { _ in }
        let jpeg = try PhotoUploadPrep.prepare(try #require(image.pngData()))
        let result = try #require(UIImage(data: jpeg))
        #expect(max(result.size.width, result.size.height) * result.scale <= UploadLimits.photoLongSide)
    }

    @Test func aClipBodyHasTheFileThePosterAndTheName() throws {
        let file = UploadFiles.directory.appending(path: "clip-test.mov")
        try Data(repeating: 9, count: 5_000).write(to: file)
        defer { UploadFiles.remove(file) }
        let job = try UploadPreparer.clip(
            file: file, contentType: "video/quicktime", thumbnail: Data([1, 2, 3]), wallId: wall, boulderId: boulder, instance: "i")
        let body = try Data(contentsOf: job.bodyFile)
        defer { UploadFiles.remove(job.bodyFile) }
        for fragment in ["name=\"file\"; filename=\"clip-test.mov\"", "Content-Type: video/quicktime", "name=\"thumbnail\"", "name=\"fileName\"\r\n\r\nclip-test.mov"] {
            #expect(body.range(of: Data(fragment.utf8)) != nil, "missing \\(fragment)")
        }
        #expect(job.target == .betaVideo(wallId: wall, boulderId: boulder))
    }

    @Test func aClipOverAGibibyteIsRefusedBeforeAnythingIsSent() throws {
        let file = UploadFiles.directory.appending(path: "huge-test.mov")
        FileManager.default.createFile(atPath: file.path(percentEncoded: false), contents: nil)
        let handle = try FileHandle(forWritingTo: file)
        try handle.truncate(atOffset: UInt64(UploadLimits.maxClipBytes) + 1)
        try handle.close()
        defer { UploadFiles.remove(file) }
        #expect(throws: UploadPrepareError.clipTooLarge) {
            _ = try UploadPreparer.clip(file: file, contentType: "video/mp4", thumbnail: nil, wallId: wall, boulderId: boulder, instance: "i")
        }
        #expect(UploadPrepareError.clipTooLarge.message == "This clip is over 1 GiB. Trim or compress it and add it again.")
    }

    // MARK: Deletes and the admin flag

    @Test func deletesGoToTheDeviceRoutes() async throws {
        let (session, base) = StubURLProtocol.session { _ in (200, Data(#"{"applied":true}"#.utf8)) }
        let service = APIGalleryWriteService(client: APIClient(baseURL: base, session: session))
        let image = UUID()
        let video = UUID()
        try await service.deletePhoto(wallId: wall, imageId: image)
        try await service.deleteClip(wallId: wall, boulderId: boulder, videoId: video)
        let requests = StubURLProtocol.recorded(for: base)
        #expect(requests.map(\.httpMethod) == ["DELETE", "DELETE"])
        #expect(requests[0].url?.path() == "/api/v1/walls/\(wall.uuidString.lowercased())/gallery/\(image.uuidString.lowercased())")
        #expect(requests[1].url?.path() == "/api/v1/walls/\(wall.uuidString.lowercased())/boulders/\(boulder.uuidString.lowercased())/beta-videos/\(video.uuidString.lowercased())")
        #expect(GalleryWriteServices.message(for: APIError.status(403), what: "photo") == "You can't delete this photo.")
    }

    @Test func onlyAnAdminCanAddPhotos() async throws {
        let wallId = wall.uuidString.lowercased()
        func facts(role: String) async -> WallFacts {
            let list = #"[{"id":"\#(wallId)","name":"Z","memberCount":3,"hasPhoto":false,"photoSha":null,"role":"\#(role)","isOwner":false}]"#
            let (session, base) = StubURLProtocol.session { request in
                request.url?.path() == "/api/v1/me/walls" ? (200, Data(list.utf8)) : (403, Data())
            }
            let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
            return await HTTPWallDataSource(client: APIClient(baseURL: base, session: session), store: ShaFileStore(folder: folder)).facts(wall)
        }
        #expect(await facts(role: "Admin").isAdmin == true)
        #expect(await facts(role: "Moderator").isAdmin == false)
        #expect(await facts(role: "Member").isAdmin == false)
    }
}
