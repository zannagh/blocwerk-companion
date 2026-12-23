import Foundation
import Testing
@testable import Blocwerk

struct CircuitRuleTests {
    private static func boulder(
        _ name: String, grade: String?, laps: [String]? = nil, parent: UUID? = nil
    ) -> BouldersDocumentBoulder {
        BouldersDocumentBoulder(
            id: UUID(), name: name, grade: grade, generation: 0, draft: nil, isHistoric: false, isArchived: false,
            createdAt: .now, publishedAt: nil, setBy: "Test", noMatch: false, kickboardFootholdsOn: true,
            handsFollowFeet: true, footColorOnly: nil,
            stats: BouldersDocumentStats(ascents: 0, ratingCount: 0, ratingAverage: nil), holds: [], customRule: nil,
            styles: nil, parentBoulderId: parent, holdType: nil, holdTypes: nil, lapGrades: laps)
    }

    private static func names(_ boulders: [BouldersDocumentBoulder], _ filter: BoulderFilter) -> [String] {
        BoulderList.apply(boulders, mine: .none, filter: filter, families: BoulderFamilies.rows(boulders)).active.map(\.name)
    }

    @Test func aNumberOfLapsCountsAtItsGrade() {
        let laps = ["6A", "6B"]
        let grades = [1, 2, 3, 4, 99].map { LapGrades.grade("5", lapGrades: laps, laps: $0) }
        #expect(grades == ["5", "6A", "6B", "6B", "6B"])
        #expect(LapGrades.grade("5", lapGrades: nil, laps: 3) == "5")
        #expect(LapGrades.grade("5", lapGrades: [], laps: 3) == "5")
    }

    @Test func aCircuitShowsItsRange() {
        #expect(LapGrades.label("5", lapGrades: ["6A", "6B"]) == "5–6B")
        #expect(LapGrades.label("6B", lapGrades: ["6A"]) == "6A–6B")
        #expect(LapGrades.label("6A", lapGrades: ["6A"]) == "6A")
        #expect(LapGrades.label("6A", lapGrades: nil) == "6A")
        #expect(LapGrades.label(nil, lapGrades: []) == nil)
    }

    @Test func theChoicesNameTheGradeOfEachNumber() {
        #expect(LapGrades.choice(1, grade: "5", lapGrades: ["6A"]) == "1 lap · 5")
        #expect(LapGrades.choice(2, grade: "5", lapGrades: ["6A"]) == "2 laps · 6A")
        #expect(LapGrades.choice(99, grade: "5", lapGrades: ["6A"]) == "99 laps · 6A")
        #expect(LapGrades.choice(2, grade: nil, lapGrades: nil) == "2 laps")
        #expect(LapGrades.maxLoggedLaps == 99)
    }

    @Test func onlyASendOrFlashOnACircuitCarriesLaps() {
        #expect(LapGrades.logged(3, type: .send, lapGrades: ["6A"]) == 3)
        #expect(LapGrades.logged(1, type: .flash, lapGrades: ["6A"]) == 1)
        #expect(LapGrades.logged(3, type: .attempt, lapGrades: ["6A"]) == nil)
        #expect(LapGrades.logged(3, type: .send, lapGrades: nil) == nil)
    }

    @Test func theRowSaysWhichMemberIsACircuit() {
        let plain = Self.boulder("Plain", grade: "6A")
        let one = Self.boulder("One", grade: "6A", laps: ["7A"], parent: plain.id)
        let two = Self.boulder("Two", grade: "6A", laps: ["6B"], parent: plain.id)
        func tag(_ boulders: [BouldersDocumentBoulder]) -> String? {
            BoulderFamilies.rows(boulders)[boulders[0].id]?.circuit
        }
        #expect(tag([plain]) == nil)
        #expect(tag([Self.boulder("Head", grade: "6A", laps: ["6B"])]) == "circuit")
        #expect(tag([plain, one]) == "circuit: One")
        #expect(tag([plain, one, two]) == "2 circuit variants")
        #expect(BoulderFamilies.rows([plain, one, two])[plain.id]?.circuitVariants == ["One", "Two"])
        #expect(BoulderFamilies.rows([plain, one, two])[plain.id]?.gradeRange == "6A–7A")
    }

    @Test func sortsByTheLowestOneLapGrade() {
        let circuit = Self.boulder("Circuit", grade: "6B", laps: ["4", "8A"])
        let boulders = [circuit, Self.boulder("Easy", grade: "6A"), Self.boulder("Hard", grade: "6C")]
        var filter = BoulderFilter()
        filter.sort = .gradeAscending
        #expect(Self.names(boulders, filter) == ["Easy", "Circuit", "Hard"])
    }

    @Test func theGradeFilterSeesLapGrades() {
        let boulders = [Self.boulder("Circuit", grade: "5", laps: ["7A"]), Self.boulder("Easy", grade: "5")]
        var filter = BoulderFilter()
        filter.gradeMin = "7A"
        #expect(Self.names(boulders, filter) == ["Circuit"])
    }

    /// As the web's `BoulderListSearch`: the row's variants' grades and a circuit's lap grades count too.
    @Test func theSearchFindsARowByEveryGradeItStandsFor() {
        let parent = Self.boulder("Parent", grade: "4", laps: ["6B"])
        let variant = Self.boulder("Other", grade: "7A", parent: parent.id)
        let boulders = [parent, variant, Self.boulder("Easy", grade: "5")]
        var filter = BoulderFilter()
        for query in ["6b", "7a", "parent 6B 7A"] {
            filter.search = query
            #expect(Self.names(boulders, filter) == ["Parent"])
        }
        filter.search = "6c"
        #expect(Self.names(boulders, filter) == [])
    }

    @Test func markVariantShowsTheRange() {
        let origin = Self.boulder("Origin", grade: "6A")
        let circuit = Self.boulder("Circuit", grade: "5", laps: ["6B"])
        let choices = VariantChoices(boulderId: origin.id, boulders: [origin, circuit], meta: nil)
        #expect(choices.choices.map(\.grade) == ["5–6B"])
    }
}
