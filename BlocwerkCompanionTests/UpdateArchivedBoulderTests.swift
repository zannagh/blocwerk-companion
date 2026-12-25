import Foundation
import Testing
@testable import Blocwerk

struct UpdateArchivedBoulderTests {
    private let gone = UUID()

    private func boulder(_ id: UUID, name: String = "Renamed", archived: Bool = true, historic: Bool = true, draft: Bool? = nil) -> BouldersDocumentBoulder {
        BouldersDocumentBoulder(
            id: id, name: name, grade: nil, generation: 0, draft: draft, isHistoric: historic,
            isArchived: archived, createdAt: Date(), publishedAt: nil,
            setBy: "Test", noMatch: false, kickboardFootholdsOn: true, handsFollowFeet: true, footColorOnly: nil,
            stats: BouldersDocumentStats(ascents: 0, ratingCount: 0, ratingAverage: nil),
            holds: [], customRule: nil, styles: nil, parentBoulderId: nil, holdType: nil, holdTypes: nil)
    }

    private func run(_ status: Int, summary: String) throws -> UpdateRunState {
        let json = #"{"id":"\#(UUID())","status":\#(status),"summary":\#(summary)}"#
        return try DocumentDecoder.decode(UpdateRunState.self, from: Data(json.utf8))
    }

    private var listed: String {
        #"{"refound":3,"bouldersToArchive":[{"id":"\#(gone)","name":"Sunrise"}]}"#
    }

    @Test func anAppliedUpdateListsWhatIsStillInTheArchive() throws {
        let applied = try run(UpdateRunState.done, summary: listed)
        #expect(applied.waitingInArchive(of: [boulder(UUID()), boulder(gone)]) == [UpdateArchivedBoulder(id: gone, name: "Renamed")])
    }

    @Test func aBoulderThatCameBackIsNotListed() throws {
        let applied = try run(UpdateRunState.done, summary: listed)
        #expect(applied.waitingInArchive(of: []).isEmpty)
        #expect(applied.waitingInArchive(of: [boulder(gone, archived: false, historic: false)]).isEmpty)
        #expect(applied.waitingInArchive(of: [boulder(gone, historic: false)]).isEmpty)
        #expect(applied.waitingInArchive(of: [boulder(gone, draft: true)]).isEmpty)
    }

    @Test func nothingIsListedBeforeApply() throws {
        let waiting = try run(UpdateRunState.readyToApply, summary: listed)
        #expect(waiting.waitingInArchive(of: [boulder(gone)]).isEmpty)
    }

    @Test(arguments: ["null", "{}", #"{"bouldersToArchive":null}"#])
    func anOlderServersRunStillReads(_ summary: String) throws {
        #expect(try run(UpdateRunState.done, summary: summary).bouldersToArchive.isEmpty)
    }

    @Test func doneSaysHowManyWentToTheArchive() throws {
        let applied = try run(UpdateRunState.done, summary: listed)
        #expect(UpdateApplyCopy.done(applied)
            == "Done. The new photos and holds are live. 1 boulder went to the archive; the wall's overview has the list.")
    }

    /// After a full reset no old hold is left to revise a boulder on: said how many, without a list.
    @Test(arguments: [(["Amber", "Birch", "Cobalt"], " 3 boulders went to the archive."), (["Amber"], " 1 boulder went to the archive."), ([], "")])
    func startingOverSaysHowManyWentToTheArchive(names: [String], line: String) throws {
        let list = names.map { "\"\($0)\"" }.joined(separator: ",")
        let summary = #"{"bouldersToArchive":null,"fullRevision":{"holdsCreated":9,"oldHoldsRetired":5,"bouldersArchived":[\#(list)]}}"#
        let applied = try run(UpdateRunState.done, summary: summary)
        #expect(UpdateApplyCopy.done(applied) == "Done. The new photos and holds are live.\(line)")
        #expect(applied.waitingInArchive(of: [boulder(gone)]).isEmpty)
    }
}
