import Foundation
import Testing
@testable import Blocwerk

/// The "Create Wall" form checks what the server checks, and sends what it takes.
struct WallCreateFormTests {
    @Test func aBlankNameIsRefused() {
        #expect(WallCreateForm().problem == "Give the wall a name.")
        #expect(WallCreateForm(name: "  \n ").problem == "Give the wall a name.")
        #expect(WallCreateForm(name: " Garage ").problem == nil)
    }

    @Test func theNameIsAtMost256AndTheDescriptionAtMost1024() {
        #expect(WallCreateForm(name: String(repeating: "a", count: 256)).problem == nil)
        #expect(WallCreateForm(name: String(repeating: "a", count: 257)).problem == "The name can be at most 256 characters.")
        #expect(WallCreateForm(name: "W", description: String(repeating: "d", count: 1024)).problem == nil)
        #expect(
            WallCreateForm(name: "W", description: String(repeating: "d", count: 1025)).problem
                == "The description can be at most 1024 characters.")
    }

    /// The server counts UTF-16 units: 129 emoji are 258 of them.
    @Test func lengthsCountAsTheServerCounts() {
        #expect(WallCreateForm(name: String(repeating: "🧗", count: 128)).problem == nil)
        #expect(WallCreateForm(name: String(repeating: "🧗", count: 129)).problem != nil)
    }

    @Test func theAngleIsClampedAndWorded() {
        #expect(WallCreateForm(name: "W", angle: 120).request(id: UUID()).angle == 90)
        #expect(WallCreateForm(name: "W", angle: -5).request(id: UUID()).angle == 0)
        #expect(WallCreateForm(angle: 30).angleText == "30° gentle overhang")
        #expect(WallCreateForm(angle: 0).angleText == "0° vertical")
    }

    @Test func theRequestIsTrimmedAndLeavesABlankDescriptionOut() throws {
        let id = UUID()
        let request = WallCreateForm(name: " Garage ", description: "  ", angle: 20).request(id: id)
        #expect(request == WallCreateRequest(clientRequestId: id, name: "Garage", description: nil, angle: 20))
        let json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(request)) as? [String: Any]
        #expect(json?["description"] == nil && json?["name"] as? String == "Garage" && json?["angle"] as? Int == 20)
        #expect((json?["clientRequestId"] as? String).flatMap(UUID.init(uuidString:)) == id)
        let back = try JSONDecoder().decode(WallCreateRequest.self, from: JSONEncoder().encode(request))
        #expect(back == request)
    }

    @Test func theAnswerDecodes() throws {
        let json = #"{"wallId":"6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a10","name":"Garage","description":null,"angle":30}"#
        let created = try DocumentDecoder.decode(WallCreated.self, from: Data(json.utf8))
        #expect(created.wallId == UUID(uuidString: "6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a10"))
        #expect(created.name == "Garage" && created.description == nil && created.angle == 30)
    }

    @Test func retryAfterBecomesMinutes() {
        #expect(RetryAfterText.sentence("120") == "Try again in 2 min.")
        #expect(RetryAfterText.sentence("61") == "Try again in 2 min.")
        #expect(RetryAfterText.sentence(nil) == "Try again later.")
        #expect(
            RetryAfterText.refusal("Too many new walls from this device. Try again later.", header: "1800")
                == "Too many new walls from this device. Try again in 30 min.")
        #expect(RetryAfterText.refusal("Slow down.", header: "60") == "Slow down. Try again in 1 min.")
        #expect(RetryAfterText.refusal(nil, header: nil) == "Too many requests. Try again later.")
    }
}
