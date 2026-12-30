import Foundation
import Testing
@testable import Blocwerk

/// Votes in the levels of a gym with its own grades.
struct LevelVoteTests {
    private static let ids = (1...3).map { _ in UUID() }
    private let offered = zip(ids, ["Green", "Yellow", "Red"]).map {
        GradeLevel(id: $0, name: $1, from: "5", to: "6A", countsAs: "5+")
    }

    private var yellow: GymVoteContext {
        GymVoteContext(offered: offered, boulder: BoulderLevel(id: Self.ids[1], name: "Yellow", from: "6A", to: "6B", exact: false))
    }

    private var openTop: GymVoteContext {
        GymVoteContext(offered: offered, boulder: BoulderLevel(id: Self.ids[2], name: "Red", from: "7B", to: nil, exact: false))
    }

    private func block(set: String = "6A+", mine: Int? = nil) throws -> GradeVoteBlock {
        let name = { (at: Int) in #"{"id":"\#(Self.ids[at].uuidString)","name":"\#(offered[at].name)"}"# }
        let json = """
            {"lap":1,"setGrade":"\(set)","setLabel":"\(set)","disputed":true,"canVote":true,"canDecide":true,
             "votes":[{"grade":"7C","label":"7C","count":2}],"below":{"grade":"6A","label":"6A"},"above":{"grade":"6B","label":"6B"},
             "levels":{"set":\(name(1)),"mine":\(mine.map(name) ?? "null"),"below":\(name(0)),"above":\(name(2)),
             "votes":[{"id":"\(Self.ids[2].uuidString)","name":"Red","count":2}]}}
            """
        return try DocumentDecoder.decode(GradeVoteBlock.self, from: Data(json.utf8))
    }

    @Test func whoSeesLevelsVotesInThem() throws {
        let offer = GradeVoteChoices(block: try block(), gym: yellow)
        #expect(offer.right == .level(Self.ids[1]))
        #expect(offer.below == GradeVoteChoice(label: "Green", pick: .level(Self.ids[0])))
        #expect(offer.above?.label == "Red")
        #expect(offer.others.map(\.label) == ["Green", "Yellow", "Red"])
        #expect(offer.otherTitle == "Another level")
    }

    @Test func whoReadsTheirUsualScaleAndAWallVoteByGrade() throws {
        for (gym, reader) in [(Optional(yellow), GradeReader(seesLevels: false)), (nil, GradeReader())] {
            let offer = GradeVoteChoices(block: try block(), gym: gym, reader: reader)
            #expect(offer.levels == nil && offer.right == .grade("6A+"))
            #expect(offer.below?.pick == .grade("6A") && offer.above?.pick == .grade("6B"))
            #expect(offer.otherTitle == "Another grade")
        }
    }

    @Test func anOpenTopOffersTheGradesAboveBesideTheLevels() throws {
        let offer = GradeVoteChoices(block: try block(set: "7B"), gym: openTop)
        #expect(offer.above?.pick == .grade("6B"), "the block's next grade, no level")
        #expect(offer.others.prefix(3).map(\.label) == ["Green", "Yellow", "Red"])
        #expect(offer.others.dropFirst(3).first?.label == "7B+")
        #expect(offer.others.dropFirst(3).allSatisfy { GradeScoring.score($0.label) > GradeScoring.score("7B") })
    }

    @Test func aVoteIsSaidAsItWasGiven() throws {
        let byLevel = GradeVoteChoices(block: try block(mine: 1), gym: yellow)
        #expect(byLevel.said(GradeLabel(grade: "6A+", label: "6A+")) == "Your vote: Yellow, felt right")
        let byGrade = GradeVoteChoices(block: try block(), gym: yellow)
        #expect(byGrade.said(GradeLabel(grade: "6C", label: "6C")) == "Your vote: 6C")
    }

    @Test func theColumnsStandInTheGymsOrderWithTheBouldersAsOneVote() throws {
        let levels = try #require(try block().levels)
        let columns = GradeVoteColumns.columns(levels, offered: offered)
        #expect(columns.map(\.label) == ["Yellow", "Red"])
        #expect(columns.map(\.count) == [1, 2])
        #expect(columns.map(\.isSet) == [true, false])
    }

    @Test func anOpenTopsGradeIsNoVote() throws {
        let columns = GradeVoteColumns.columns(try block(set: "7B"), isOpenTop: true)
        #expect(columns.map(\.label) == ["7C"] && !columns.contains(where: \.isSet))
        #expect(openTop.isOpenTop && !yellow.isOpenTop)
    }

    @Test func atAnOpenTopTheHarderGradesShowForWhoSeesLevelsToo() throws {
        let block = try block(set: "7B")
        let shown = GradeVoteColumns.shown(block, levels: block.levels, gym: openTop)
        #expect(shown.map(\.label) == ["7C"] && shown.first?.count == 2)
        #expect(GradeVoteColumns.shown(block, levels: block.levels, gym: yellow).map(\.label) == ["Yellow", "Red"])
    }

    @Test func aPageWithOtherLevelsThanTheVotesIsStale() throws {
        let block = try block()
        #expect(!yellow.isStale([block]))
        #expect(openTop.isStale([block]), "another level than the boulder's")
        #expect(GymVoteContext().isStale([block]), "switched on meanwhile")
        var off = block
        off.levels = nil
        #expect(yellow.isStale([off]) && !GymVoteContext().isStale([off]))
    }

    @Test func aLevelIsSentAsItsIdAndNoGrade() throws {
        let block = try block()
        let body = String(decoding: try JSONEncoder().encode(GradeVoteRequest(pick: .level(Self.ids[0]), on: block)), as: UTF8.self)
        #expect(body.contains(#""levelId":"\#(Self.ids[0].uuidString)""#) && !body.contains(#""grade""#))
        #expect(GradeVoteRequest(pick: .grade("6C"), on: block) == GradeVoteRequest(grade: "6C", setGradeSeen: "6A+", lap: 1))
    }

    @Test func theDecisionSaysWhatStays() throws {
        let block = try block()
        let to = GradeLabel(grade: "7C", label: "7C")
        #expect(GradeVoteWords.move(block, to: to, in: block.levels) == "Set 7C, stays level Yellow")
        #expect(GradeVoteWords.keep(block, in: block.levels, isOpenTop: false) == "Keep Yellow")
        #expect(GradeVoteWords.keep(block, in: nil, isOpenTop: true) == "Keep ≥ 6A+")
    }
}
