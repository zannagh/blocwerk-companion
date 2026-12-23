import Foundation
import Testing
@testable import Blocwerk

/// Reporting a gym: no wall, nobody to block, nothing hidden.
@MainActor
struct GymReportTests {
    private let gym = UUID(uuidString: "6B1B0C2E-1111-4A6F-9C11-00000000A001")!

    private var target: ReportTarget {
        ReportTarget(kind: .gym, targetId: gym, wallId: nil)
    }

    @Test func theReportNamesNoWall() throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        let body = try encoder.encode(ReportBody(target, reason: .spam, note: ""))
        #expect(String(decoding: body, as: UTF8.self) == #"{"kind":"Gym","reason":"Spam","targetId":"\#(gym.uuidString)"}"#)
    }

    @Test func aGymNeedsNoWallAndAPersonStillDoes() {
        #expect(target.isReportable)
        #expect(!ReportTarget(kind: .person, targetId: UUID(), wallId: nil).isReportable)
    }

    @Test func nobodyIsOfferedForBlockingAndTheGymIsNotHidden() {
        #expect(target.author == nil)
        #expect(!ReportKind.gym.hidesWhenReported && ReportKind.gym.noun == "gym")
    }

    @Test func theSheetSaysWhoReadsIt() {
        #expect(ReportComposeStep.audience(for: .gym) == "The operator of this Blocwerk instance sees your report.")
        #expect(ReportComposeStep.audience(for: .boulder).hasPrefix("The wall's admins and the operator"))
    }

    @Test func theMenuIsNotThereForTheOwnerNorOnAHiddenGym() throws {
        func read(_ fields: String) throws -> Gym {
            let json = #"{"id":"\#(gym.uuidString)","name":"Boulder Gym","address":"Munich",\#(fields)}"#
            return try DocumentDecoder.decode(Gym.self, from: Data(json.utf8))
        }
        #expect(try read(#""isHidden":false,"isOwner":false"#).offersReport)
        #expect(try read(#""isHidden":false"#).offersReport)
        #expect(try !read(#""isHidden":false,"isOwner":true"#).offersReport)
        #expect(try !read(#""isHidden":true,"isOwner":false"#).offersReport)
    }
}
