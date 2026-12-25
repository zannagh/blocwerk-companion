import Foundation
import Testing
@testable import Blocwerk

/// The highlight "Missing details": which holds are in which chip, its number, and that it follows the edits.
@MainActor
struct HoldMissingDetailsTests {
    private static let ids = (0..<6).map { _ in UUID() }

    private func hold(
        _ index: Int, color: String? = "blue", handType: String? = "Jug", category: String = "Hand", material: String? = nil,
        kickboard: Bool = false, kind: PanelHoldChange.Kind? = nil
    ) -> PanelHold {
        PanelHold(
            id: Self.ids[index], x: 0.1 + 0.1 * Double(index), y: 0.5, radius: 0.02, shapePoints: nil, color: color,
            hasProposedColor: false, category: category, material: material, handType: handType, isOnKickboard: kickboard,
            needsReview: false, isVirtual: false, change: kind.map { PanelHoldChange(kind: $0, text: "\($0)") })
    }

    private func session(_ holds: [PanelHold]) async -> HoldEditorSession {
        let model = HoldEditorModel(panelId: UUID(), source: PanelHoldSource(
            load: { _ in holds },
            save: { _, _ in .saved(PanelHoldSaved(savedIds: [:], retired: [], holds: [])) }))
        await model.load()
        return HoldEditorSession(model: model, tools: nil)
    }

    private func missing(_ session: HoldEditorSession) throws -> EditorHighlight {
        try #require(session.highlights.first { $0.key == .missing })
    }

    @Test func eachKindOfHoldIsInItsChip() async throws {
        let session = await session([
            hold(0, color: nil), hold(1, color: "", handType: nil), hold(2, handType: nil, material: "Wood", kickboard: true),
            hold(3, handType: nil, category: "Foot"), hold(4, color: nil, category: "Foot"), hold(5),
        ])
        let missing = try missing(session)
        #expect(missing.chips.map(\.name) == ["No colour", "No grip type"])
        #expect(Set(missing.chips[0].lines.keys) == [Self.ids[0], Self.ids[1], Self.ids[4]])
        #expect(Set(missing.chips[1].lines.keys) == [Self.ids[2]])
        #expect(missing.chips.map(\.startsOff) == [false, true])
        #expect(missing.chips[0].lines[Self.ids[0]] == "It has no colour yet")
        #expect(missing.chips[1].lines[Self.ids[2]] == "It has no grip type yet")
        #expect(missing.count == 3)
        session.show(.missing)
        #expect(session.walkHolds.count == 3)
        #expect(session.walkLines.first == "3 holds without a colour")
        #expect(session.lit?[Self.ids[2]]?.isFaint == true)
        session.highlight.choose("nt", of: .missing)
        #expect(session.walkLines.first == "1 hold without a grip type")
    }

    @Test func emptyOnlyWithoutAHoldInEitherChip() async throws {
        let complete = try missing(await session([hold(0), hold(1, handType: nil, category: "Foot")]))
        #expect(complete.isEmpty)
        #expect(complete.nothing == "Every hold has its colour and its grip type")
        let gripOnly = try missing(await session([hold(0, handType: nil)]))
        #expect(!gripOnly.isEmpty)
        #expect(gripOnly.count == 0)
    }

    @Test func anEditTakesAHoldOutAndUndoBringsItBack() async throws {
        let session = await session([hold(0, color: nil, handType: nil), hold(1, color: nil), hold(2, color: nil)])
        session.show(.missing)
        session.walk(1)
        #expect(session.walkLines == ("1 of 3", "It has no colour yet"))
        session.paintHold(Self.ids[0], "red")
        #expect(try missing(session).count == 2)
        #expect(try missing(session).chips[1].count == 1)
        #expect(session.model.selectedId == Self.ids[0])
        #expect(session.walkLines.first == "2 holds without a colour")
        session.walk(1)
        #expect(session.model.selectedId == Self.ids[1])
        session.model.change(Self.ids[0]) { $0.handType = "Crimp" }
        #expect(try missing(session).chips[1].count == 0)
        session.undo()
        session.undo()
        #expect(try missing(session).count == 3)
    }

    @Test func aHoldNotFoundAgainCountsWithItsSwitchOnly() async throws {
        let session = await session([hold(0, color: nil), hold(1, color: nil, kind: .notFound)])
        session.show(.missing)
        #expect(try missing(session).count == 1)
        #expect(session.shownHolds.map(\.id) == [Self.ids[0]])
        session.layers.notFound = true
        #expect(try missing(session).count == 2)
        #expect(session.shownHolds.count == 2)
    }
}
