import Foundation
import Synchronization
import Testing
import UIKit
@testable import Blocwerk

@MainActor
struct UploadDeleteTests {
    @Test func deletesGoToTheDeviceRoutes() async throws {
        let (session, base) = StubURLProtocol.session { _ in (200, Data(#"{"applied":true}"#.utf8)) }
        let service = APIGalleryWriteService(client: APIClient(baseURL: base, session: session))
        let image = UUID()
        let video = UUID()
        try await service.deletePhoto(wallId: UploadTestKit.wall, imageId: image)
        try await service.deleteClip(at: .wall(UploadTestKit.wall), boulderId: UploadTestKit.boulder, videoId: video)
        let requests = StubURLProtocol.recorded(for: base)
        #expect(requests.map(\.httpMethod) == ["DELETE", "DELETE"])
        #expect(requests[0].url?.path() == "/api/v1/walls/\(UploadTestKit.wall.uuidString.lowercased())/gallery/\(image.uuidString.lowercased())")
        #expect(requests[1].url?.path() == "/api/v1/walls/\(UploadTestKit.wall.uuidString.lowercased())/boulders/\(UploadTestKit.boulder.uuidString.lowercased())/beta-videos/\(video.uuidString.lowercased())")
        #expect(GalleryWriteServices.message(for: APIError.status(403), what: "photo") == "You can't delete this photo.")
    }

    @Test func onlyAnAdminCanAddPhotos() async throws {
        let wallId = UploadTestKit.wall.uuidString.lowercased()
        func facts(role: String) async -> WallFacts {
            let list = #"[{"id":"\#(wallId)","name":"Z","memberCount":3,"hasPhoto":false,"photoSha":null,"role":"\#(role)","isOwner":false}]"#
            let (session, base) = StubURLProtocol.session { request in
                request.url?.path() == "/api/v1/me/walls" ? (200, Data(list.utf8)) : (403, Data())
            }
            let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
            return await HTTPWallDataSource(client: APIClient(baseURL: base, session: session), store: ShaFileStore(folder: folder)).facts(UploadTestKit.wall)
        }
        #expect(await facts(role: "Admin").isAdmin == true)
        #expect(await facts(role: "Moderator").isAdmin == false)
        #expect(await facts(role: "Member").isAdmin == false)
    }}
