import Foundation
import Synchronization
@testable import Blocwerk

/// What the visitor's tests share: the answers of the four routes and an instance that gives them.
enum VisitorGymSamples {
    static let gym = GymMapSamples.gym
    static let (cave, slab) = (GymMapSamples.cave, GymMapSamples.slab)
    static let boulder = GymMapSamples.id("d001")

    /// Every field that may be absent is null.
    static let bare = #"{"id":"\#(boulder)","name":"B","grade":null,"holdColor":null,"setOn":null,"rule":null,"place":null}"#

    static let gymJSON = """
        {"id":"\(gym)","name":"Hall","address":"Street 1",
         "sections":[{"id":"\(cave)","name":"Cave","boulderCount":1,"lastSet":null,"holdColors":["red"]},
                     {"id":"\(slab)","name":"Slab","boulderCount":1,"lastSet":null,"holdColors":[]}],
         "map":{"floors":[{"id":"\(GymMapSamples.ground)","name":"Ground","width":20,"height":20,"outline":null,"walls":[],
          "sections":[
           {"id":"\(cave)","name":"Cave","points":[{"x":0,"y":0},{"x":9,"y":0},{"x":9,"y":9},{"x":0,"y":9}]},
           {"id":"\(slab)","name":"Slab","points":[{"x":10,"y":10},{"x":19,"y":10},{"x":19,"y":19},{"x":10,"y":19}]}],
          "labels":[]}]}}
        """

    static func section(_ id: UUID, boulder end: String, at place: Int) -> String {
        """
        {"id":"\(id)","gymId":"\(gym)","name":"S","boulders":[
         {"id":"\(GymMapSamples.id(end))","name":"B","grade":"6A","holdColor":"red","setOn":"2026-12-20",
          "rule":null,"place":{"x":\(place),"y":\(place)}}]}
        """
    }

    static let answer = #"{"gymId":"\#(gym)","sectionId":"\#(cave)","sectionName":"Cave","boulder":\#(bare)}"#

    /// The four routes of one gym.
    static func routes(_ request: URLRequest) -> (Int, Data) {
        let path = request.url?.path() ?? ""
        let text: String
        if path.contains("/sections/") {
            text = path.lowercased().contains(cave.uuidString.lowercased())
                ? section(cave, boulder: "d001", at: 2) : section(slab, boulder: "d002", at: 12)
        } else if path.contains("/boulders/") {
            text = answer
        } else {
            text = gymJSON
        }
        return (200, Data(text.utf8))
    }

    static func api(
        headers: [String: String] = [:], _ handler: @escaping StubURLProtocol.Handler = routes
    ) -> (VisitorGymAPI, URL) {
        let (session, base) = StubURLProtocol.session(headers: headers, handler)
        return (VisitorGymAPI(instance: base, session: session), base)
    }

    /// The answers in turn; the last one stays.
    static func turns(_ answers: [(Int, String)], headers: [String: String] = [:]) -> (VisitorGymAPI, URL) {
        let left = Mutex(answers)
        return api(headers: headers) { _ in
            let (status, text) = left.withLock { $0.count > 1 ? $0.removeFirst() : $0[0] }
            return (status, Data(text.utf8))
        }
    }
}
