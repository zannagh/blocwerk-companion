import CoreGraphics
import Foundation
import SwiftUI
import Testing
@testable import Blocwerk

/// The highlight "Usage": the web editor's count, its steps, the chip that starts off, and the numbers on the holds.
@MainActor
struct HoldUsageHighlightTests {
    private static let ids = (0..<8).map { _ in UUID() }
    private static let counts = [0, 1, 2, 3, 4, 5, 6, 9]

    private func hold(_ index: Int, _ kind: PanelHoldChange.Kind? = nil) -> PanelHold {
        PanelHold(
            id: Self.ids[index], x: 0.1 + 0.1 * Double(index), y: 0.5, radius: 0.02, shapePoints: nil, color: "blue",
            hasProposedColor: false, category: "Hand", material: nil, handType: nil, isOnKickboard: false, needsReview: false,
            isVirtual: false, change: kind.map { PanelHoldChange(kind: $0, text: "\($0)") })
    }

    private func session(_ holds: [PanelHold]? = nil, known: Bool = true) async -> HoldEditorSession {
        let loaded = holds ?? (0..<8).map { hold($0) }
        let model = HoldEditorModel(panelId: UUID(), source: PanelHoldSource(
            load: { _ in loaded },
            save: { _, _ in .saved(PanelHoldSaved(savedIds: [:], retired: [], holds: [])) }))
        await model.load()
        if known {
            model.know(HoldUses(counts: Dictionary(uniqueKeysWithValues: zip(Self.ids, Self.counts)), known: Set(Self.ids)))
        }
        return HoldEditorSession(model: model, tools: nil)
    }

    private func usage(_ session: HoldEditorSession) throws -> EditorHighlight {
        try #require(session.highlights.first { $0.key == .usage })
    }

    @Test func theStepsBorders() async throws {
        let usage = try usage(await session())
        #expect(usage.chips.map(\.name) == ["Never", "1", "2–3", "4–5", "6+"])
        let members = usage.chips.map { chip in Self.ids.indices.filter { chip.lines[Self.ids[$0]] != nil }.map { Self.counts[$0] } }
        #expect(members == [[0], [1], [2, 3], [4, 5], [6, 9]])
        #expect(usage.chips[0].lines[Self.ids[0]] == "No boulder uses it")
        #expect(usage.chips[1].lines[Self.ids[1]] == "Used by 1 boulder")
        #expect(usage.chips[3].lines[Self.ids[5]] == "Used by 5 boulders")
        #expect(usage.count == 7)
        #expect(!usage.isEmpty)
    }

    @Test func neverStartsOffAndIsBrightAloneOnly() async throws {
        let session = await session()
        session.show(.usage)
        let never = Self.ids[0]
        #expect(session.lit?.count == 8)
        #expect(session.lit?[never]?.isFaint == true)
        #expect(session.lit?[Self.ids[1]]?.isFaint == false)
        #expect(session.walkHolds.count == 7)
        #expect(session.walkLines == ("7 holds in use", "Go through them one by one"))
        #expect(session.numbers == Dictionary(uniqueKeysWithValues: zip(Self.ids.dropFirst(), Self.counts.dropFirst())))
        session.highlight.choose("u0", of: .usage)
        #expect(session.lit?.keys.map { $0 } == [never])
        #expect(session.lit?[never]?.isFaint == false)
        #expect(session.numbers.isEmpty)
        #expect(session.walkLines.first == "1 hold never used")
        session.walk(1)
        #expect(session.walkLines == ("1 of 1", "No boulder uses it"))
        session.highlight.choose("u0", of: .usage)
        #expect(session.walkHolds.count == 7)
    }

    @Test func withEveryHoldNeverTheHighlightIsNotEmpty() async throws {
        let session = await session([hold(0)])
        session.show(.usage)
        let usage = try usage(session)
        #expect(!usage.isEmpty)
        #expect(usage.count == 0)
        #expect(session.lit?[Self.ids[0]]?.isFaint == true)
        #expect(session.walkHolds.isEmpty)
        #expect(session.walkLines == ("0 holds in use", "Nothing is left to look at"))
    }

    @Test func whileTheBouldersAreNotKnownItIsPending() async throws {
        let session = await session(known: false)
        session.show(.usage)
        let usage = try usage(session)
        #expect(usage.pending == "One moment")
        #expect(!usage.isEmpty)
        #expect(usage.chips.allSatisfy { $0.count == 0 })
        #expect(session.lit == nil)
        #expect(session.walkHolds.isEmpty)
        #expect(session.walkLines == ("Usage", "One moment"))
    }

    @Test func aCountThatCouldNotBeReadSaysSoAndIsAskedForAgain() async throws {
        let session = await session(), model = session.model
        await session.toolMadeChange()
        session.show(.usage)
        #expect(session.walkLines == ("Usage", "One moment"))
        model.knowAgain(nil, age: model.usesAge)
        #expect(session.walkLines == ("Usage", "The boulders could not be read. Turn it off and on again."))
        session.show(nil)
        session.show(.usage)
        #expect(session.usageRequests == 2)
        model.knowAgain(HoldUses(counts: [Self.ids[1]: 3], known: Set(Self.ids)), age: model.usesAge)
        #expect(try usage(session).pending == nil)
        #expect(session.walkLines.first == "1 hold in use")
    }

    /// The page hands over what it has when it comes back on screen: nothing must not take back that the read failed.
    @Test func noCountKeepsTheFailedRead() async throws {
        let session = await session(), model = session.model
        await session.toolMadeChange()
        session.show(.usage)
        model.knowAgain(nil, age: model.usesAge)
        model.know(nil)
        #expect(session.walkLines == ("Usage", "The boulders could not be read. Turn it off and on again."))
    }

    @Test func aCountReadBeforeTheLastChangeIsNotTaken() async {
        let model = await session().model
        await model.load()
        let age = model.usesAge
        await model.load()
        model.knowAgain(HoldUses(counts: [:], known: Set(Self.ids)), age: age)
        #expect(model.uses == nil)
        model.knowAgain(HoldUses(counts: [:], known: Set(Self.ids)), age: model.usesAge)
        #expect(model.uses != nil && !model.isUsesOld)
    }

    @Test func anAddedHoldIsNeverAndASavedOneTheCountDoesNotKnowIsInNoStep() async throws {
        let unknown = PanelHold(
            id: UUID(), x: 0.5, y: 0.2, radius: 0.02, shapePoints: nil, color: "red", hasProposedColor: false, category: "Hand",
            material: nil, handType: nil, isOnKickboard: false, needsReview: false, isVirtual: false, change: nil)
        let session = await session([hold(0), hold(1), unknown])
        session.model.add(x: 0.5, y: 0.9)
        let added = try #require(session.model.selected)
        let chips = try usage(session).chips
        #expect(chips[0].lines[added.id] == "No boulder uses it")
        #expect(chips.allSatisfy { $0.lines[unknown.id] == nil })
        #expect(added.uses(in: session.model.uses) == 0)
        #expect(added.uses(in: nil) == 0)
        #expect(EditedHold(unknown).uses(in: session.model.uses) == nil)
    }

    @Test func aHoldNotFoundAgainCountsWithItsSwitchOnly() async throws {
        let session = await session([hold(1), hold(2, .notFound)])
        session.show(.usage)
        #expect(try usage(session).count == 1)
        #expect(session.shownHolds.map(\.id) == [Self.ids[1]])
        session.layers.notFound = true
        #expect(try usage(session).count == 2)
        #expect(session.shownHolds.count == 2)
    }

    /// Drafts and historic boulders count, archived ones do not, the kickboard rule adds nothing, linked holds are one.
    @Test func theCountIsTheWebEditors() async throws {
        let wall = try await FixtureWallDataSource().wall(WallFixtureIDs.variants)
        let holds = try #require(wall.holds?.holds)
        let (used, twin, archived, other) = (holds[0].id, holds[1].id, holds[2].id, holds[3].id)
        func boulder(_ ids: [UUID], draft: Bool = false, historic: Bool = false, isArchived: Bool = false) -> BouldersDocumentBoulder {
            BouldersDocumentBoulder(
                id: UUID(), name: "Test", grade: nil, generation: 0, draft: draft ? true : nil, isHistoric: historic,
                isArchived: isArchived, createdAt: Date(), publishedAt: nil,
                setBy: "Test", noMatch: false, kickboardFootholdsOn: true, handsFollowFeet: true, footColorOnly: nil,
                stats: BouldersDocumentStats(ascents: 0, ratingCount: 0, ratingAverage: nil),
                holds: ids.map { BouldersDocumentHold(holdId: $0, type: "Normal", usage: "HandAndFoot") },
                customRule: nil, styles: nil, parentBoulderId: nil, holdType: nil, holdTypes: nil)
        }
        let data = WallData(
            wall: wall.wall, holds: wall.holds,
            boulders: BouldersDocument(v: 1, wallId: WallFixtureIDs.variants, boulders: [
                boulder([used]), boulder([used, twin], draft: true), boulder([twin], historic: true),
                boulder([used, archived], isArchived: true),
            ]),
            comments: nil, mine: wall.mine)
        let uses = try #require(HoldUses(data, linkPairs: [[used, twin]], photos: 2))
        #expect(uses.of(used) == 3)
        #expect(uses.of(twin) == 3)
        #expect(uses.of(archived) == 0)
        // By name, drafts and historic ones told apart, the archived one left out; twins are one hold.
        #expect(uses.boulders(of: used)?.map(\.isHistoric).filter { $0 }.count == 1)
        #expect(uses.boulders(of: twin) == uses.boulders(of: used))
        #expect(uses.boulders(of: archived) == [])
        #expect(uses.boulders(of: UUID()) == nil)
        #expect(uses.of(other) == 0)
        for kickboard in holds where kickboard.onKickboard && kickboard.id != used && kickboard.id != twin {
            #expect(uses.of(kickboard.id) == 0)
        }
        #expect(HoldUses(data, linkPairs: nil, photos: 2) == nil)
    }

    @Test func numbersNeedRoomAndTheLargestHoldGoesFirst() {
        let look = HighlightLook(color: .white, dash: [], sign: nil, painted: true)
        func mark(_ x: CGFloat, _ side: CGFloat, number: Int?) -> HoldHighlightMark {
            let path = Path(CGRect(x: x - side / 2, y: 0, width: side, height: side))
            return HoldHighlightMark(look: look, path: path, number: number)
        }
        // Middles 10 apart: the larger keeps its number. 23 is too small, 24 is enough; one without a number takes no room.
        let numbered = HoldHighlightDrawing.numbered([
            mark(100, 30, number: 1), mark(110, 40, number: 2), mark(200, 23, number: 3), mark(300, 24, number: 4),
            mark(400, 50, number: nil), mark(405, 24, number: 5),
        ])
        #expect(numbered.compactMap(\.number) == [2, 4, 5])
    }
}
