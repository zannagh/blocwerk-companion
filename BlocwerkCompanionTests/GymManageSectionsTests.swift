import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// The page with all sections of a gym, for the people who run it.
@MainActor
struct GymManageSectionsTests {
    private nonisolated static let gym = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000a001")!

    /// An instance that keeps the names added to it; a climber is refused the closed sections.
    private func model(isTeam: Bool) -> GymManageSectionsModel {
        let names = Mutex<[String]>([])
        let (session, base) = StubURLProtocol.session { request in
            let path = request.url!.path()
            if path.hasSuffix("/closed") {
                return (isTeam ? 200 : 403, Data("[]".utf8))
            }
            if request.httpMethod == "POST" {
                let name = (try? JSONDecoder().decode([String: String].self, from: request.httpBody ?? Data()))?["name"] ?? ""
                let count = names.withLock { $0.append(name); return $0.count }
                return (200, Data(#"{"id":"\#(Self.id(count))","name":"\#(name)"}"#.utf8))
            }
            let all = names.withLock { $0 }.enumerated().map { index, name in
                #"{"id":"\#(Self.id(index + 1))","name":"\#(name)","boulderCount":0,"holdColors":[]}"#
            }
            return (200, Data("[\(all.joined(separator: ","))]".utf8))
        }
        return GymManageSectionsModel(gymId: Self.gym, service: APIGymService(client: APIClient(baseURL: base, session: session)))
    }

    private nonisolated static func id(_ number: Int) -> String {
        "6b1b0c2e-1111-4a6f-9c11-00000000e00\(number)"
    }

    @Test func oneIsAddedAfterTheOtherOnThePage() async {
        let model = model(isTeam: true)
        await model.load()
        #expect(model.isOffered && model.open?.isEmpty == true)
        for name in ["Slab", "Roof"] {
            model.addition.name = name
            await model.add()
            #expect(model.added?.name == name && model.addition.name.isEmpty)
        }
        #expect(model.open?.map(\.name) == ["Slab", "Roof"])
    }

    @Test func aClimberIsOfferedNothing() async {
        let model = model(isTeam: false)
        await model.load()
        #expect(!model.isOffered && model.error == nil)
    }
}
