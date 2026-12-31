import Foundation
import Testing
@testable import Blocwerk

/// The entries as the server sends them, their groups and where each one leads.
struct AttentionListTests {
    private let wall = UUID()
    private let gym = UUID()

    private func entry(_ kind: String, path: String = "/x", wallId: UUID? = nil, gymId: UUID? = nil) -> AttentionEntry {
        AttentionEntry(
            kind: kind, group: "Reports", entryId: UUID(), title: "t", time: .now, path: path, wallId: wallId, gymId: gymId)
    }

    @Test func theServersAnswerIsRead() throws {
        let json = #"""
        {"count":2,"moreReports":1,"entries":[{"kind":"DisputedGrade","group":"WallsAndBoulders","id":"\#(wall)",
        "title":"Arete: 6A or 6A+?","text":null,"detail":"d","time":"2026-12-30T10:00:00.1234567+00:00","path":"/walls/w",
        "wallId":"\#(wall)","gymId":null,"grade":{"lap":1,"setGrade":"6A","moveTo":"6A+"},
        "answers":["MoveGrade","KeepGrade"],"website":null}]}
        """#
        let list = try DocumentDecoder.decode(AttentionList.self, from: Data(json.utf8))
        #expect(list.count == 2 && list.moreReports == 1)
        #expect(list.entries.first?.known == .disputedGrade && list.entries.first?.grade?.moveTo == "6A+")
    }

    @Test func groupsComeInTheWebsitesOrderAndUnknownKindsAreLeftOut() {
        var report = entry("Report")
        var newGym = entry("NewGym")
        var unknown = entry("Something")
        report = AttentionEntry(kind: report.kind, group: "Reports", entryId: UUID(), title: "r", time: .now, path: "/")
        newGym = AttentionEntry(kind: newGym.kind, group: "NewGyms", entryId: UUID(), title: "g", time: .now, path: "/")
        unknown = AttentionEntry(kind: unknown.kind, group: "Approvals", entryId: UUID(), title: "u", time: .now, path: "/")
        let list = AttentionList(count: 3, entries: [newGym, unknown, report])
        #expect(list.groups.map(\.title) == ["Reports", "New gyms"])
    }

    @Test func wallsEntriesOpenInTheApp() {
        #expect(AttentionDestination.of(entry("AccessRequest", wallId: wall)) == .app([.wall(wall), .wallSettings(wall)]))
        #expect(AttentionDestination.of(entry("WallUpdate", wallId: wall)) == .app([.wall(wall), .wallUpdate(wall)]))
        let report = entry("Report", path: "/walls/\(wall)?view=settings", wallId: wall)
        #expect(AttentionDestination.of(report) == .app([.wall(wall), .wallReports(wall)]))
    }

    @Test func aGymsDisputeAndReportsOpenInTheGym() {
        let dispute = entry("DisputedGrade", wallId: wall, gymId: gym)
        #expect(AttentionDestination.of(dispute) == .app([
            .gym(gym), .gymSection(gymId: gym, sectionId: wall),
            .sectionBoulder(gymId: gym, sectionId: wall, boulderId: dispute.entryId),
        ]))
        let report = entry("Report", path: "/gyms/\(gym)/reports", gymId: gym)
        #expect(AttentionDestination.of(report) == .app([.gym(gym), .gymReports(gym)]))
    }

    @Test(arguments: ["GymSuggestion", "WallRequest", "GymClaim", "HoldProduct", "TrainingPhotos"])
    func whatTheAppHasNoPageForOpensOnTheWebsite(kind: String) {
        #expect(AttentionDestination.of(entry(kind, path: "/administration/x")) == .web("/administration/x"))
    }

    @Test func theAdministratorsReportQueueIsOnTheWebsite() {
        let report = entry("Report", path: "/administration/reports", wallId: wall)
        #expect(AttentionDestination.of(report) == .web("/administration/reports"))
    }
}
