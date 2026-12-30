import Foundation
import Testing
@testable import Blocwerk

/// The mark on a disputed grade: the rule (the server's cases), the words, and which label gets it.
struct DisputedGradeTests {
    @Test(arguments: [
        ("6B+", "6C,6C,6C,6C+", false, "6C"), ("6C", "6B+,6B+,6B+", false, "6B+"), ("6B", "6C,6C", false, "6B+"),
        ("6B+", "6C", false, nil), ("6B+", "6C", true, "6B+/6C"), ("6B+", "6B+", false, nil),
        ("V5", "7A,7A", false, "6C+"), ("6B+/6C", "6B+/6C", false, nil), (nil, "6C", false, nil),
    ] as [(String?, String, Bool, String?)])
    func theGradeNearestToThePoints(set: String?, votes: String, inBetween: Bool, expected: String?) {
        #expect(DisputedGrade.countsAs(set: set, votes: votes.components(separatedBy: ","), inBetween: inBetween) == expected)
    }

    @Test func aVoteCountsAtMostTwoGradesAway() {
        #expect(DisputedGrade.score(set: "6B", votes: ["8A"]) == DisputedGrade.score(set: "6B", votes: ["6C"]))
        #expect(DisputedGrade.score(set: "6B", votes: ["6C"]) == 6500)
        #expect(DisputedGrade.score(set: "6B", votes: ["nonsense"]) == 6330)
        #expect(DisputedGrade.score(set: nil, votes: ["6C"]) == 0)
    }

    @Test func theMarksSayOneSentence() {
        #expect(GradeMark.exact("6B+", countsAs: "6C") == GradeMark(
            bubble: "6C?", spoken: "Grade 6B+, disputed, counts as about 6C for now"))
        #expect(GradeMark.exact("6B+", countsAs: nil) == GradeMark(
            bubble: "?", spoken: "Grade 6B+, disputed, still counts as 6B+"))
        #expect(GradeMark.oneOfSeveral("6A–6C").spoken == "Grade 6A to 6C, one of its grades is disputed")
    }

    private func boulder(_ id: UUID, grade: String?, laps: [String]? = nil) throws -> BouldersDocumentBoulder {
        let grades = grade.map { #","grade":"\#($0)""# } ?? ""
        let lapGrades = laps.map { #","lapGrades":["\#($0.joined(separator: #"",""#))"]"# } ?? ""
        let json = #"{"id":"\#(id.uuidString)","name":"B","generation":0,"isHistoric":false,"isArchived":false,"#
            + #""createdAt":"2026-11-28T01:55:08+00:00","setBy":"Pia","noMatch":false,"kickboardFootholdsOn":true,"#
            + #""handsFollowFeet":true,"stats":{"ascents":0,"ratingCount":0},"holds":[]\#(grades)\#(lapGrades)}"#
        return try DocumentDecoder.decode(BouldersDocumentBoulder.self, from: Data(json.utf8))
    }

    @Test func theListMarksARowForItselfOrItsVariants() throws {
        let (own, variant, ungraded) = (UUID(), UUID(), UUID())
        let marks = GradeMarks(
            [GradeDispute(boulderId: own, lap: 1, grade: "6C"), GradeDispute(boulderId: ungraded, lap: 1, grade: "6C")],
            boulders: [try boulder(own, grade: "6B+"), try boulder(ungraded, grade: nil)])
        #expect(marks.on("6B+", boulder: own, lapGrades: nil)?.bubble == "6C?")
        #expect(marks.on("6B+", boulder: variant, lapGrades: nil) == nil)
        #expect(marks.on("6A–6B+", boulder: variant, lapGrades: nil, variants: [own])?.bubble == "?")
        #expect(marks.on("6B", boulder: ungraded, lapGrades: nil) == nil)
    }

    /// The bubble speaks in the scale of the label it sits on, whatever the reader's is.
    @Test(arguments: [
        ("6B+", "6C", "6B+", "6C?"), ("V4+", "6C", "V4+", "V5?"), ("5+", "6A", "V2", "?"), ("5+", "6A", "5+", "6A?"),
    ])
    func theBubbleSpeaksInTheLabelsScale(set: String, countsAs: String, shown: String, bubble: String) throws {
        let id = UUID()
        let marks = GradeMarks([GradeDispute(boulderId: id, lap: 1, grade: countsAs)], boulders: [try boulder(id, grade: set)])
        #expect(marks.on(shown, boulder: id, lapGrades: nil)?.bubble == bubble)
    }

    @Test func thePageOfAReaderOfVGradesMarksInTheLabelsScale() {
        let id = UUID()
        let block = GradeVoteBlock(
            lap: 1, setGrade: "6B+", setLabel: "V4+", disputed: true, votes: [GradeVoteCount(grade: "6C", label: "V5", count: 4)])
        let marks = GradeMarks(boulderId: id, blocks: [block], inBetween: false)
        #expect(marks.on("6B+", boulder: id, lapGrades: nil)?.bubble == "6C?")
        #expect(GradeAverage.of(block, inBetween: false)?.label == "V5")
    }

    @Test func aCircuitsRangeAsksAndItsLapsSayTheGrade() throws {
        let id = UUID()
        let marks = GradeMarks(
            [GradeDispute(boulderId: id, lap: 2, grade: "7A")],
            boulders: [try boulder(id, grade: "6B", laps: ["6C", "7A"])])
        #expect(marks.on("6B–7A", boulder: id, lapGrades: ["6C", "7A"])?.bubble == "?")
        #expect(marks.onLap("6C", boulder: id, lap: 2)?.bubble == "7A?")
        #expect(marks.onLap("6B", boulder: id, lap: 1) == nil)
    }

    @Test func thePagesMarksComeFromTheVoteAnswer() throws {
        let id = UUID()
        var block = GradeVoteBlock(
            lap: 1, setGrade: "6B+", setLabel: "6B+", votes: [GradeVoteCount(grade: "6C", label: "6C", count: 1)])
        #expect(GradeMarks(boulderId: id, blocks: [block], inBetween: true) == GradeMarks())
        block.disputed = true
        let marks = GradeMarks(boulderId: id, blocks: [block], inBetween: true)
        #expect(marks.on("6B+", boulder: id, lapGrades: nil)?.bubble == "6B+/6C?")
        #expect(GradeAverage.of(block, inBetween: false) == GradeAverage(label: "6B+", score: 6585, countsAs: nil))
    }

    /// In a gym's open top level the instance counts a vote further up than the app's own average does.
    @Test func theInstancesOwnWordOnWhatItCountsAsWins() throws {
        func block(_ extra: String) throws -> GradeVoteBlock {
            let json = """
                {"lap":1,"setGrade":"7B","setLabel":"7B","disputed":true,
                 "votes":[{"grade":"7C+","label":"7C+","count":1}],"canVote":true,"canDecide":false\(extra)}
                """
            return try DocumentDecoder.decode(GradeVoteBlock.self, from: Data(json.utf8))
        }
        let said = try block(#","countsAs":"7C+""#)
        #expect(GradeAverage.of(said, inBetween: false)?.label == "7C+")
        #expect(GradeAverage.of(said, inBetween: false)?.countsAs == "7C+")
        // Null is the instance saying "still the set grade", whatever the app would make of the votes.
        let still = try block(#","countsAs":null"#)
        #expect(still.countsAs == ServerCountsAs(grade: nil))
        #expect(GradeAverage.of(still, inBetween: false)?.label == "7B")
        // An older instance leaves it out: the app's own rule, as before.
        let older = try block("")
        #expect(older.countsAs == nil)
        #expect(GradeAverage.of(older, inBetween: false)?.countsAs
            == DisputedGrade.countsAs(set: "7B", votes: ["7C+"], inBetween: false))
        // Kept and read again, the three stay apart.
        for kept in [said, still, older] {
            #expect(try JSONDecoder().decode(GradeVoteBlock.self, from: JSONEncoder().encode(kept)) == kept)
        }
    }

    @Test func theLineStandsOnTheGradeTheCaptionNames() throws {
        func block(_ extra: String) throws -> GradeVoteBlock {
            let json = """
                {"lap":1,"setGrade":"7B","setLabel":"V8","disputed":true,
                 "votes":[{"grade":"7C+","label":"V10","count":1}],"canVote":true,"canDecide":false\(extra)}
                """
            return try DocumentDecoder.decode(GradeVoteBlock.self, from: Data(json.utf8))
        }
        let older = try #require(GradeAverage.of(try block(""), inBetween: false))
        let own = DisputedGrade.score(set: "7B", votes: ["7C+"])
        #expect(older.score == own && older.countsAs != "7C+")
        // The instance counts further up: caption and line both say so, in the reader's scale.
        let further = try #require(GradeAverage.of(try block(#","countsAs":"7C+""#), inBetween: false))
        #expect(further.label == "V10" && further.score == GradeScoring.score("7C+"))
        let still = try #require(GradeAverage.of(try block(#","countsAs":null"#), inBetween: false))
        #expect(still.label == "V8" && still.score == GradeScoring.score("7B"))
        // Where both say the same, the line stays between the columns as before.
        let same = try #require(GradeAverage.of(try block(#","countsAs":"\#(older.countsAs ?? "")""#), inBetween: false))
        #expect(same.score == own)
    }

    @Test func theAverageStandsBetweenTheColumns() {
        let columns = [6330, 6670].map { GradeVoteColumn(label: "\($0)", count: 1, isSet: false, score: $0) }
        let place = GradeVoteColumns.place(columns, score: 6500)
        #expect(place.column == 0 && abs(place.towards - 0.5) < 0.001)
        #expect(GradeVoteColumns.place(columns, score: 7000) == (1, 0))
    }
}
