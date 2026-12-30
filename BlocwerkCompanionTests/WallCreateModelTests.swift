import Foundation
import Synchronization
import Testing
import UIKit
@testable import Blocwerk

/// "Create Wall" through the HTTP admin service against a stub instance.
@MainActor
struct WallCreateModelTests {
    private let wallId = UUID(uuidString: "6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a10")!

    private var created: Data {
        Data(#"{"wallId":"\#(wallId.uuidString.lowercased())","name":"Garage","description":null,"angle":30}"#.utf8)
    }

    private func service(
        headers: [String: String] = [:], _ handler: @escaping StubURLProtocol.Handler
    ) -> (HTTPWallAdminService, URL) {
        let (session, base) = StubURLProtocol.session(headers: headers, handler)
        let client = APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_a"), session: session)
        return (HTTPWallAdminService(client: client), base)
    }

    private func model(photo: Data? = nil) -> WallCreateModel {
        let model = WallCreateModel(memory: .isolated())
        model.form = WallCreateForm(name: "Garage", angle: 30)
        model.setPhoto(photo.map { WallCreatePhoto(jpeg: $0, preview: nil) })
        return model
    }

    @Test func aWallWithItsPhotoLandsOnTheWall() async throws {
        let created = created
        let (admin, base) = service { request in
            request.httpMethod == "POST" ? (200, created) : (200, Data(#"{"photoSha":"abc"}"#.utf8))
        }
        let model = model(photo: Data([1, 2, 3]))
        model.autoDetect = false
        await model.submit(admin)

        #expect(model.phase == .created(wallId, photoProblem: nil))
        let sent = StubURLProtocol.recorded(for: base)
        #expect(sent.map(\.httpMethod) == ["POST", "PUT"])
        #expect(sent[0].url?.path() == "/api/v1/walls")
        let body = try JSONDecoder().decode(WallCreateRequest.self, from: sent[0].httpBody ?? Data())
        #expect(body == WallCreateRequest(clientRequestId: model.requestId, name: "Garage", description: nil, angle: 30))
        #expect(sent[1].url?.path() == "/api/v1/walls/\(WallPaths.id(wallId))/photo")
        #expect(sent[1].url?.query()?.hasSuffix("&autoDetect=false") == true)
        #expect(sent[1].httpBody == Data([1, 2, 3]) && sent[1].value(forHTTPHeaderField: "Content-Type") == "image/jpeg")
    }

    @Test func withoutAPhotoNothingIsUploaded() async {
        let created = created
        let (admin, base) = service { _ in (200, created) }
        let model = model()
        await model.submit(admin)
        #expect(model.phase == .created(wallId, photoProblem: nil))
        #expect(StubURLProtocol.recorded(for: base).count == 1)
    }

    @Test func aRetryReusesTheRequestId() async throws {
        let created = created
        let calls = Mutex(0)
        let (admin, base) = service { _ in
            calls.withLock { value -> Int in value += 1; return value } == 1 ? (500, Data()) : (200, created)
        }
        let model = model()
        await model.submit(admin)
        #expect(model.phase == .editing && model.failure == "The instance could not do this (500).")
        await model.submit(admin)
        #expect(model.phase == .created(wallId, photoProblem: nil) && model.failure == nil)
        let ids = try StubURLProtocol.recorded(for: base).map {
            try JSONDecoder().decode(WallCreateRequest.self, from: $0.httpBody ?? Data()).clientRequestId
        }
        #expect(ids.count == 2 && Set(ids).count == 1)
    }

    @Test func theCapShowsTheServersMessage() async {
        let (admin, _) = service { _ in (409, Data(#"{"message":"You can own at most 20 walls."}"#.utf8)) }
        let model = model()
        await model.submit(admin)
        #expect(model.phase == .editing && model.failure == "You can own at most 20 walls." && !model.isUnavailable)
    }

    @Test func tooManyWallsSaysWhenToTryAgain() async {
        let refusal = Data(#"{"message":"Too many new walls from this device. Try again later."}"#.utf8)
        let (admin, _) = service(headers: ["Retry-After": "1500"]) { _ in (429, refusal) }
        let model = model()
        await model.submit(admin)
        #expect(model.failure == "Too many new walls from this device. Try again in 25 min.")
    }

    @Test func aFailedPhotoStillLandsOnTheNewWall() async {
        let created = created
        let (admin, _) = service { request in
            request.httpMethod == "POST" ? (200, created) : (500, Data(#"{"message":"The photo could not be stored."}"#.utf8))
        }
        let model = model(photo: Data([1]))
        await model.submit(admin)
        #expect(
            model.phase == .created(
                wallId, photoProblem: "The photo was not sent: The photo could not be stored. Add it in the wall's settings."))
    }

    @Test func anOlderInstanceOffersTheWeb() async {
        let (admin, _) = service { _ in (404, Data()) }
        let model = model()
        await model.submit(admin)
        #expect(model.isUnavailable && model.phase == .editing)
        #expect(model.failure == "This instance cannot create walls from the app yet. Create the wall on the web.")
    }

    @Test func anInvalidFormIsNotSent() async {
        let (admin, base) = service { _ in (200, Data()) }
        let model = WallCreateModel(memory: .isolated())
        #expect(!model.canSubmit)
        await model.submit(admin)
        #expect(model.failure == "Give the wall a name." && StubURLProtocol.recorded(for: base).isEmpty)
    }

    @Test func aPhotoOver10MBIsRefused() {
        let model = model()
        model.setPhoto(WallCreatePhoto(jpeg: Data(count: WallCreatePhotoPrep.limit + 1), preview: nil))
        #expect(model.photo == nil && model.failure == "The photo must be under 10 MB.")
    }

    @Test func myWallsIsReadAgainOnlyOnceACreateReachedTheInstance() async {
        #expect(!model().mayHaveCreated)
        let (older, _) = service { _ in (404, Data()) }
        let unavailable = model()
        await unavailable.submit(older)
        #expect(!unavailable.mayHaveCreated)
        let (failing, _) = service { _ in (500, Data()) }
        let lost = model()
        await lost.submit(failing)
        #expect(lost.mayHaveCreated && lost.phase == .editing)
        let created = created
        let (photoFails, _) = service { request in request.httpMethod == "POST" ? (200, created) : (500, Data()) }
        let landed = model(photo: Data([1]))
        await landed.submit(photoFails)
        #expect(landed.mayHaveCreated)
    }

    /// A replay whose wall was deleted since answers a bare 404: that is not an older instance, and the next tap makes a
    /// new wall with a new request id.
    @Test func aReplayOfADeletedWallStartsANewAttempt() async throws {
        let created = created
        let calls = Mutex(0)
        let (admin, base) = service { _ in
            switch calls.withLock({ value -> Int in value += 1; return value }) {
            case 1: (500, Data())
            case 2: (404, Data())
            default: (200, created)
            }
        }
        let model = model()
        await model.submit(admin)
        await model.submit(admin)
        #expect(!model.isUnavailable && model.failure == WallCreateModel.goneMessage && model.phase == .editing)
        await model.submit(admin)
        #expect(model.phase == .created(wallId, photoProblem: nil))
        let ids = try StubURLProtocol.recorded(for: base).map {
            try JSONDecoder().decode(WallCreateRequest.self, from: $0.httpBody ?? Data()).clientRequestId
        }
        #expect(ids.count == 3 && ids[0] == ids[1] && ids[2] != ids[1])
    }

    @Test func theSettingsPhotoSendsTheDetectionChoice() async throws {
        let (admin, base) = service { _ in (200, Data(#"{"photoSha":"abc"}"#.utf8)) }
        let settings = WallAdminModel(wallId: wallId, scanFirstMemory: .isolated())
        await settings.uploadPhoto(admin, data: Data([1]), contentType: "image/jpeg", autoDetect: false)
        let sent = try #require(StubURLProtocol.recorded(for: base).last)
        #expect(sent.url?.query()?.hasSuffix("&autoDetect=false") == true && settings.failure == nil)
    }

    @Test func thePreviewIsSmall() throws {
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        let image = UIGraphicsImageRenderer(size: CGSize(width: 2_000, height: 1_000), format: format).image { context in
            UIColor.gray.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 2_000, height: 1_000))
        }
        let jpeg = try #require(image.jpegData(compressionQuality: 0.8))
        let preview = try #require(WallCreatePhotoPrep.preview(of: jpeg))
        #expect(max(preview.size.width, preview.size.height) * preview.scale <= 800)
    }
}
