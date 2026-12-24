import Foundation
import Testing
@testable import Blocwerk

struct BoulderListTests {
    private static let base = Date(timeIntervalSince1970: 1_800_000_000)

    private static func boulder(
        _ name: String, grade: String? = nil, minute: Int = 0, parent: UUID? = nil, archived: Bool = false,
        historic: Bool = false, draft: Bool = false, rating: Double? = nil
    ) -> BouldersDocumentBoulder {
        BouldersDocumentBoulder(
            id: UUID(), name: name, grade: grade, generation: 0, draft: draft ? true : nil, isHistoric: historic,
            isArchived: archived, createdAt: base.addingTimeInterval(Double(minute) * 60), publishedAt: nil,
            setBy: "Test", noMatch: false, kickboardFootholdsOn: true, handsFollowFeet: true, footColorOnly: nil,
            stats: BouldersDocumentStats(ascents: 0, ratingCount: rating == nil ? 0 : 1, ratingAverage: rating),
            holds: [], customRule: nil, styles: nil, parentBoulderId: parent, holdType: nil, holdTypes: nil)
    }

    private static func apply(_ boulders: [BouldersDocumentBoulder], _ filter: BoulderFilter = .init(),
                              mine: MineMarks = .none) -> BoulderListResult {
        BoulderList.apply(boulders, mine: mine, filter: filter, families: BoulderFamilies.rows(boulders))
    }

    @Test func scoresFontAndVGrades() {
        #expect(GradeScoring.score("6B") == 6330)
        #expect(GradeScoring.score("V4-") == 6330)
        #expect(GradeScoring.score("VB") == 3000)
        #expect(GradeScoring.score("hard") == 0)
        #expect(GradeScoring.score(nil) == 0)
        #expect(GradeScale.vGrades.filter { $0 == "V2" }.count == 1)
    }

    @Test func groupsVariantsUnderTheirParent() {
        let parent = Self.boulder("Parent", grade: "6A")
        let variant = Self.boulder("Variant", grade: "6C", parent: parent.id)
        let draft = Self.boulder("Draft variant", grade: "8A", parent: parent.id, draft: true)
        let families = BoulderFamilies.rows([parent, variant, draft])
        #expect(families[variant.id] == nil)
        #expect(families[draft.id] != nil)
        #expect(families[parent.id]?.variantCount == 1)
        #expect(families[parent.id]?.gradeRange == "6A–6C")
        #expect(Self.apply([parent, variant, draft]).active.map(\.name) == ["Parent", "Draft variant"])
    }

    @Test func sortsNewestFirstWithHistoricLastAndArchiveApart() {
        let old = Self.boulder("Old", minute: 1)
        let new = Self.boulder("New", minute: 3)
        let historic = Self.boulder("Historic", minute: 5, historic: true)
        let archived = Self.boulder("Archived", minute: 4, archived: true)
        let result = Self.apply([old, new, historic, archived])
        #expect(result.active.map(\.name) == ["New", "Old", "Historic"])
        #expect(result.archived.map(\.name) == ["Archived"])
        #expect(BoulderList.activeCount([old, new, historic, archived]) == 3)
    }

    @Test func sortsByGradeWithUngradedLast() {
        let boulders = [Self.boulder("None"), Self.boulder("Hard", grade: "7A"), Self.boulder("Easy", grade: "5")]
        var filter = BoulderFilter()
        filter.sort = .gradeAscending
        #expect(Self.apply(boulders, filter).active.map(\.name) == ["Easy", "Hard", "None"])
        filter.sort = .gradeDescending
        #expect(Self.apply(boulders, filter).active.map(\.name) == ["Hard", "Easy", "None"])
    }

    @Test func gradeRangeKeepsTheUngraded() {
        let boulders = [Self.boulder("None"), Self.boulder("Hard", grade: "7A"), Self.boulder("Easy", grade: "V1")]
        var filter = BoulderFilter()
        filter.gradeMin = "6A"
        #expect(Set(Self.apply(boulders, filter).active.map(\.name)) == ["None", "Hard"])
        #expect(filter.activeCount == 1)
    }

    @Test func searchesNamesAndVariantNames() {
        let parent = Self.boulder("Crimpfest")
        let variant = Self.boulder("Sloper edition", parent: parent.id)
        var filter = BoulderFilter()
        filter.search = "sloper"
        #expect(Self.apply([parent, variant], filter).active.map(\.name) == ["Crimpfest"])
    }

    @Test func filtersByTheReadersMarks() {
        let tried = Self.boulder("Tried")
        let sent = Self.boulder("Sent")
        let mine = MineMarks(ticks: [
            MineDocumentTick(boulderId: tried.id, attempts: 2, sent: false, flashed: false, lastAt: Self.base),
            MineDocumentTick(boulderId: sent.id, attempts: 1, sent: true, flashed: false, lastAt: Self.base),
        ], favourites: [sent.id], projects: [])
        var filter = BoulderFilter()
        filter.notDone = true
        #expect(Self.apply([tried, sent], filter, mine: mine).active.map(\.name) == ["Tried"])
        filter = BoulderFilter()
        filter.favourites = true
        #expect(Self.apply([tried, sent], filter, mine: mine).active.map(\.name) == ["Sent"])
        filter = BoulderFilter()
        filter.sort = .myAttempts
        #expect(Self.apply([sent, tried], filter, mine: mine).active.map(\.name) == ["Tried", "Sent"])
    }

    @Test func keptBoundsSayTheirScale() {
        #expect(GradeScale.isFont(min: "3+", max: nil) == true && GradeScale.isFont(min: nil, max: "7A") == true)
        #expect(GradeScale.isFont(min: "V2", max: nil) == false && GradeScale.isFont(min: nil, max: nil) == nil)
    }
}
