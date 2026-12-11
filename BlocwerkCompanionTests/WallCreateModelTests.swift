import Foundation
import Synchronization
import Testing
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
        let model = WallCreateModel()
        model.form = WallCreateForm(name: "Garage", angle: 30)
        model.setPhoto(photo)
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
        #expect(model.phase == .editing && model.failure == "The instance refused this (500).")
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
        let model = WallCreateModel()
        #expect(!model.canSubmit)
        await model.submit(admin)
        #expect(model.failure == "Give the wall a name." && StubURLProtocol.recorded(for: base).isEmpty)
    }

    @Test func aPhotoOver10MBIsRefused() {
        let model = model()
        model.setPhoto(Data(count: WallCreateModel.photoLimit + 1))
        #expect(model.photo == nil && model.failure == "The photo must be under 10 MB.")
    }
}
