import Foundation
import Testing
@testable import Blocwerk

/// Filtering by a style or hold type: what is offered, how the list and the dots stand, and what a visitor gets.
@MainActor
struct SectionStyleFilterTests {
    private typealias Samples = SectionStyleSamples

    private let boulders = [
        SectionStyleSamples.listed("once", dynamic: 1), SectionStyleSamples.listed("gym", gym: ["Dynamic"]),
        SectionStyleSamples.listed("twice", dynamic: 2), SectionStyleSamples.listed("once too", dynamic: 1),
        SectionStyleSamples.listed("plain", gym: ["Slabby"]),
    ]

    @Test func whatIsThereIsOfferedAndTheGymsWordStandsFirstThenByVotes() {
        #expect(SectionFilter.tags(of: boulders).map(\.name) == ["Dynamic", "Slabby"])
        var filter = SectionFilter(like: Samples.dynamic)
        let shown = filter.matches(in: boulders, usesFont: true)
        #expect(shown.map(\.name) == ["once", "gym", "twice", "once too"])
        let groups = SectionTagGroup.groups(of: shown, like: Samples.dynamic)
        #expect(groups.map(\.heading) == ["The gym says dynamic", "Climbers say dynamic"])
        #expect(groups.map { $0.boulders.map(\.name) } == [["gym"], ["twice", "once", "once too"]])
        #expect(groups[1].climbers(of: groups[1].boulders[0], like: Samples.dynamic) == 2)
        #expect(SectionTagGroup.groups(of: [shown[1]], like: Samples.dynamic).count == 1)
        filter.dropGone(from: boulders)
        #expect(filter.like == Samples.dynamic)
        filter.dropGone(from: [boulders[4]])
        #expect(filter.like == nil)
    }

    @Test func theMapsFilterKnowsIt() {
        var filter = GymMapFilter(colors: ["red"], from: "6A", like: Samples.dynamic)
        #expect(filter.isSet && filter.words == "Red · 6A and up · Dynamic" && GymMapFilter(like: Samples.dynamic).isSet)
        #expect(filter.matches(color: "red", grade: "6B", usesFont: true, tags: boulders[0].tags))
        #expect(!filter.matches(color: "red", grade: "6B", usesFont: true, tags: boulders[4].tags))
        filter.dropGone(colors: ["red"], grades: ["6A"], tags: [])
        #expect(filter.like == nil)
    }

    @Test func aDotOnlyClimbersCallItIsPaleOnBothMaps() async throws {
        let json = GymMapSamples.json
            .replacingOccurrences(
                of: #""place":{"x":2,"y":2}"#,
                with: #""place":{"x":2,"y":2},"tags":{"styles":[],"holdTypes":[],"votedStyles":[{"name":"Dynamic","count":1}],"votedHoldTypes":[]}"#)
            .replacingOccurrences(
                of: #""place":{"x":15,"y":15}"#,
                with: #""place":{"x":4,"y":4},"tags":{"styles":["Dynamic"],"holdTypes":[],"votedStyles":[],"votedHoldTypes":[]}"#)
        let (service, _) = Samples.service { _ in (200, json) }
        let page = GymMapModel(gymId: GymMapSamples.gym, service: service)
        page.sections = GymMapSamples.sections
        await page.load()
        #expect(page.tags == [Samples.dynamic] && page.isFilterable)
        page.narrow(GymMapFilter(like: Samples.dynamic))
        let floor = try #require(page.floor)
        #expect(page.dots(of: floor).map(\.isPale) == [true, false])
        #expect(page.heading.detail == "Dynamic. Pale dots are what climbers say.")
        page.isList = true
        #expect(page.heading.detail == "Dynamic")

        let piece = SectionMapModel(gymId: GymMapSamples.gym, sectionId: GymMapSamples.cave, service: service)
        var listed = boulders[0]
        listed.place = GymMapPoint(x: 2, y: 2)
        await piece.load(for: SectionBoulders(
            id: GymMapSamples.cave, name: "Cave", isClosed: false, hasArchive: false, boulders: [listed]))
        #expect(piece.dots(of: [listed], reader: GradeReader(), like: Samples.dynamic).map(\.isPale) == [true])
        #expect(piece.dots(of: [listed], reader: GradeReader()).map(\.isPale) == [false])
    }

    @Test func aPaleDotKeepsLessThanADoneOneAndPaleWins() {
        var dot = GymMapDot(id: UUID(), sectionId: UUID(), at: .zero, colors: ["red"], grade: nil, checks: 2)
        #expect(dot.share == 0.6)
        dot.isPale = true
        #expect(dot.share == 0.4)
        // Black on the light floor, 60 % of FBFAF7.
        #expect(GymMapDot.dimmed(0x000000, on: 0xFBFAF7, share: 0.4) == 0x979694)
    }

    @Test func aVisitorGetsTheGymsWordOnThePageAndNeitherVotesNorAFilter() async throws {
        let answer = VisitorGymSamples.answer.replacingOccurrences(
            of: #""place":null"#, with: #""place":null,"styles":["Dynamic"],"holdTypes":[]"#)
        let (api, _) = VisitorGymSamples.api { _ in (200, Data(answer.utf8)) }
        let service = VisitorGymService(api: api)
        let detail = try #require(try await service.boulder(VisitorGymSamples.boulder, in: VisitorGymSamples.gym))
        #expect(detail.tags == SectionTags(styles: ["Dynamic"]) && detail.maySayStyles == nil && detail.myStyles == nil)
        let (older, _) = VisitorGymSamples.api()
        let bare = try await VisitorGymService(api: older).boulder(VisitorGymSamples.boulder, in: VisitorGymSamples.gym)
        #expect(bare != nil && bare?.tags == nil)
        let list = VisitorGymSamples.section(VisitorGymSamples.cave, boulder: "d001", at: 2)
            .replacingOccurrences(of: #""rule":null"#, with: #""rule":null,"styles":["Dynamic"],"holdTypes":["Crimp"]"#)
        let (listing, _) = VisitorGymSamples.api { _ in (200, Data(list.utf8)) }
        let section = try #require(try await VisitorGymService(api: listing).boulders(
            of: VisitorGymSamples.cave, in: VisitorGymSamples.gym, archived: false))
        let offered = SectionFilter.tags(of: section.boulders)
        #expect(section.boulders.count == 1 && offered.isEmpty)
    }
}
