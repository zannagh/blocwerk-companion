import Foundation
import Testing
@testable import Blocwerk

/// Wall Training's requests as the instance reads them, and its answers decoded.
struct WallTrainingRoutesTests {
    private let id = UUID(uuidString: "7F000000-0000-4000-8000-000000000001")!
    private let projectJSON = Data(#"""
        {"id":"7f000000-0000-4000-8000-000000000001","title":"Spraywall","state":"Draft","detection":"Done","imageWidth":4032,
        "imageHeight":3024,"createdAt":"2026-12-10T20:15:00.123+00:00","blurry":true,"similar":[{"id":"7f000000-0000-4000-8000-000000000002","title":"Old one"}],
        "rights":{"source":"OpenLicence","detail":null,"licenceName":"CC BY","licenceText":"Notice","authorCredit":"Sam","accepted":true},
        "rightsMissing":null,"statement":"I may share it.","openLicences":["CC0","CC BY","CC BY-SA"]}
        """#.utf8)

    private func client(_ status: Int = 200, _ body: Data) -> (HTTPWallTrainingService, URL) {
        let (session, base) = StubURLProtocol.session { _ in (status, body) }
        return (HTTPWallTrainingService(client: APIClient(baseURL: base, session: session)), base)
    }

    @Test func theProjectDecodesWithItsStatement() async throws {
        let (service, base) = client(200, projectJSON)
        let project = try await service.project(id)
        #expect(project.rights.source == .openLicence && project.rights.licenceName == "CC BY" && project.blurry)
        #expect(project.similar.map(\.title) == ["Old one"] && project.facts == "4032 × 3024 pixels · Draft")
        #expect(StubURLProtocol.recorded(for: base).first?.url?.path() == "/api/v1/me/wall-training/projects/7f000000-0000-4000-8000-000000000001")
        #expect(try JSONDecoder().decode(TrainingRights.self, from: JSONEncoder().encode(project.rights)) == project.rights)
    }

    @Test func theOverviewOfAnAccountThatDoesNotSeeIt() async throws {
        let (service, _) = client(200, Data(#"{"visible":false,"enabled":false,"usage":null,"projects":[]}"#.utf8))
        #expect(try await service.overview() == .hidden)
    }

    @Test func theUploadIsTheWebFormsMultipartPhoto() async throws {
        let (service, base) = client(200, Data(#"{"id":"7f000000-0000-4000-8000-000000000001"}"#.utf8))
        #expect(try await service.upload(Data([0xFF, 0xD8, 0xFF])) == id)
        let request = try #require(StubURLProtocol.recorded(for: base).first)
        #expect(request.httpMethod == "POST" && request.url?.path() == "/api/v1/me/wall-training/projects")
        let type = try #require(request.value(forHTTPHeaderField: "Content-Type"))
        #expect(type.hasPrefix("multipart/form-data; boundary="))
        let body = String(decoding: try #require(request.httpBody), as: UTF8.self)
        #expect(body.contains("Content-Disposition: form-data; name=\"photo\"; filename=\"photo.jpg\""))
        #expect(body.contains("Content-Type: image/jpeg"))
    }

    @Test func theChangesUseTheirRoutesAndBodies() async throws {
        let (service, base) = client(200, projectJSON)
        _ = try await service.rename(id, title: "Moonboard")
        _ = try await service.saveRights(id, TrainingRights(source: .ownPhoto, detail: nil, licenceName: nil, licenceText: nil, authorCredit: nil, accepted: true))
        _ = try await service.editAgain(id)
        _ = try await service.withdraw(id)
        let requests = StubURLProtocol.recorded(for: base)
        #expect(requests.map(\.httpMethod) == ["PATCH", "PUT", "POST", "POST"])
        #expect(requests.compactMap { $0.url?.lastPathComponent } == ["7f000000-0000-4000-8000-000000000001", "rights", "edit-again", "withdraw"])
        let rename = try JSONSerialization.jsonObject(with: try #require(requests[0].httpBody)) as? [String: String]
        #expect(rename == ["title": "Moonboard"])
        let rights = try JSONSerialization.jsonObject(with: try #require(requests[1].httpBody)) as? [String: Any]
        #expect(rights?["source"] as? String == "OwnPhoto" && rights?["accepted"] as? Bool == true)
    }

    @Test func aRefusalIsTheInstancesSentence() async {
        let (service, _) = client(403, Data(#"{"message":"Wall Training is not switched on for this account."}"#.utf8))
        await #expect(throws: APIError.rejected(message: "Wall Training is not switched on for this account.")) {
            try await service.upload(Data())
        }
        let (busy, _) = client(429, Data())
        await #expect(throws: APIError.rateLimited(retryAfter: nil)) { _ = try await busy.overview() }
        #expect(TrainingText.message(for: APIError.rateLimited(retryAfter: 3)) == "Too many changes at once. Wait a moment and try again.")
        let (gone, _) = client(404, Data())
        await #expect(throws: APIError.status(404)) { try await gone.delete(id) }
    }
}
