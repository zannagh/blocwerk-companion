import Foundation
import Testing
@testable import Blocwerk

struct DepthSourceTests {
    /// The package records raw depth and says so; smoothed depth is not requested at all.
    @Test func theManifestNamesTheRawDepthSemantic() throws {
        let data = try JSONEncoder().encode(CaptureSettings())
        let object = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])

        #expect(object["depthSemantic"] as? String == "sceneDepth")
        #expect((object["depthSource"] as? String)?.hasPrefix("sceneDepth (raw") == true)
    }
}
