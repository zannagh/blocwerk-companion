import Foundation
import Testing
@testable import Blocwerk

struct HealthWireTests {
    @Test func theSyncListIsRead_withOffsetsAndFractions() throws {
        let json = """
        {"activities":[{"id":"6F0C0C0A-1111-2222-3333-444455556666","revision":3,
        "startedAt":"2026-12-03T17:00:00+00:00","lastEventAt":"2026-12-03T18:00:00.5+00:00",
        "start":"2026-12-03T18:00:00+01:00","end":"2026-12-03T18:00:00+00:00","timeSource":"LiveSession",
        "durationMinutes":60,"durationIsManual":false,"gymImport":false,"boulderCount":1,"hangboardCount":0,
        "pullupCount":0,"effort":null,"effortSource":null}],"complete":true}
        """

        let page = try DocumentDecoder.decode(HealthSyncPage.self, from: Data(json.utf8))

        #expect(page.activities.first?.revision == 3)
        #expect(page.activities.first?.start == page.activities.first?.startedAt)
    }

    @Test func onlyTimesAndEffortAreSent() throws {
        let update = HealthTimeUpdate(activityId: UUID(), revision: 2, start: HealthTestData.ago(60), end: HealthTestData.now)

        let body = try JSONSerialization.jsonObject(with: JSONEncoder().encode(HealthTimeBody(update))) as? [String: Any]

        #expect(Set(body?.keys.map { $0 } ?? []) == ["revision", "start", "end"])
        #expect(body?["end"] as? String == "2027-01-15T08:00:00Z")
        #expect(APIHealthService.syncPath(since: HealthTestData.now).hasSuffix("/sync?since=2027-01-15T08:00:00Z"))
    }
}
