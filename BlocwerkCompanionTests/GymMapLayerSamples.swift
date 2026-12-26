import Foundation
@testable import Blocwerk

/// The sample map of `GymMapSamples` with what was added to a floor later.
enum GymMapLayerSamples {
    static let square = #"[{"x":1,"y":1},{"x":4,"y":1},{"x":4,"y":4},{"x":1,"y":4}]"#
    /// Beside every section.
    static let beside = #"[{"x":1,"y":20},{"x":5,"y":20},{"x":5,"y":25},{"x":1,"y":25}]"#

    static let parts = """
        "climbing":[{"id":"\(GymMapSamples.id("c001"))","points":\(square)}],
        "mats":[{"id":"\(GymMapSamples.id("c002"))","points":\(beside)}],
        "stairs":[{"id":"\(GymMapSamples.id("c003"))","x":10,"y":24,"width":3,"height":5,"turn":30}],
        """

    /// The ground floor with `more` in it, before its walls.
    static func json(_ more: String) -> String {
        GymMapSamples.json.replacingOccurrences(of: #""name":"Ground","#, with: #""name":"Ground",\#(more)"#)
    }

    static func floor(_ json: String) throws -> GymMapFloor {
        let response = try JSONDecoder().decode(GymMapResponse.self, from: Data(json.utf8))
        return response.map!.floors[0]
    }
}
