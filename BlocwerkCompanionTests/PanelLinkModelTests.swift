import Foundation
import Synchronization
import Testing
@testable import Blocwerk

@MainActor
struct PanelLinkModelTests {
    private let wide = WallFixtureIDs.wide

    private func model() async throws -> (PanelLinkModel, WallData) {
        let data = try await FixtureWallDataSource().wall(wide)
        let panels = WallPanelGrid(wall: data.wall, holds: data.holds).panels.filter { $0.id != nil }
        let model = PanelLinkModel(panels: panels, source: .fixture(data, pairs: [], panelCount: panels.count))
        await model.load()
        return (model, data)
    }

    @Test func linkingTwoPickedHoldsCountsAndClearsThePicks() async throws {
        let (model, _) = try await model()
        let left = try #require(model.holds(.left).first?.id)
        let right = try #require(model.holds(.right).first?.id)
        #expect(!model.canLink)
        model.tap(left, on: .left)
        model.tap(right, on: .right)
        #expect(model.canLink)
        await model.link()
        #expect(model.createdCount == 1 && model.pick(.left) == nil && model.pick(.right) == nil)
        #expect(model.between == [HoldLinkPair(a: left, b: right)])
        #expect(model.state(left) == .linked && model.mark(left, on: .left) == "1")
        #expect(model.status?.linkCount == 1)

        // Tapping a linked hold shows its link with its number on both photos.
        model.tap(right, on: .right)
        #expect(model.preview?.number == 1 && model.preview?.pair.involves(left) == true)

        await model.breakLink(try #require(model.between.first))
        #expect(model.between.isEmpty && model.preview == nil && model.state(left) == .unlinked)
    }

    @Test func finalizingAndShowingTheReminderAgain() async throws {
        let (model, _) = try await model()
        #expect(!model.isFinalized)
        await model.setFinalized(true)
        #expect(model.isFinalized)
        await model.setFinalized(false)
        #expect(!model.isFinalized)
    }

    @Test func aRefusalShowsTheInstancesSentenceAndKeepsThePicks() async throws {
        let data = try await FixtureWallDataSource().wall(wide)
        let panels = WallPanelGrid(wall: data.wall, holds: data.holds).panels.filter { $0.id != nil }
        let fixture = HoldLinkSource.fixture(data, pairs: [], panelCount: panels.count)
        let clash = "One of these holds is already linked to another hold on the other photo. Break that link first."
        let refusing = HoldLinkSource(
            holds: fixture.holds, links: fixture.links,
            link: { _, _ in throw APIError.rejected(message: clash) },
            unlink: fixture.unlink, finalize: fixture.finalize)
        let model = PanelLinkModel(panels: panels, source: refusing)
        await model.load()
        let left = try #require(model.holds(.left).first?.id)
        let right = try #require(model.holds(.right).first?.id)
        model.tap(left, on: .left)
        model.tap(right, on: .right)
        await model.link()
        #expect(model.failure == clash && model.pick(.left) == left && model.createdCount == 0)
    }

    @Test func aPanelShownOnOneSideCannotBeChosenOnTheOther() async throws {
        let (model, _) = try await model()
        let left = try #require(model.panel(.left))
        let right = try #require(model.panel(.right))
        await model.choose(left, on: .right)
        #expect(model.panel(.right) == right)
    }

    @Test func oneLivePanelLoadsNothingAndSaysSo() async {
        let model = PanelLinkModel(
            panels: [WallPanel(id: UUID(), col: 0, row: 0, sha: nil, isOutdated: false)],
            source: HoldLinkSource(
                holds: { _ in Issue.record("no holds without a pair"); return [] }, links: { Issue.record("no read"); throw APIError.notHTTP },
                link: { _, _ in throw APIError.notHTTP }, unlink: { _, _ in throw APIError.notHTTP }, finalize: { _ in throw APIError.notHTTP }))
        await model.load()
        #expect(model.isLoaded && model.panels.count == 1 && model.panel(.left) == nil)
    }

    @Test func aPanelWhoseHoldsCannotBeReadIsNotShown() async throws {
        let panel = { (col: Int) in WallPanel(id: UUID(), col: col, row: 0, sha: nil, isOutdated: false) }
        let (first, second, third) = (panel(0), panel(1), panel(2))
        let hold = { (x: Double) in
            PanelHold(id: UUID(), x: x, y: 0.5, radius: 0.02, shapePoints: nil, color: nil, hasProposedColor: false,
                      category: "Hand", material: nil, handType: nil, isOnKickboard: false, needsReview: false, isVirtual: false)
        }
        let held = [first.id!: [hold(0.1)], second.id!: [hold(0.2)]]
        let model = PanelLinkModel(panels: [first, second, third], source: HoldLinkSource(
            holds: { id in
                guard let holds = held[id] else { throw APIError.status(500) }
                return holds
            },
            links: { HoldLinksResponse(panelCount: 3, linkCount: 0, linksFinalized: false, pairs: []) },
            link: { _, _ in throw APIError.notHTTP }, unlink: { _, _ in throw APIError.notHTTP }, finalize: { _ in throw APIError.notHTTP }))
        await model.load()
        let shown = try #require(model.holds(.right).first?.id)
        model.tap(shown, on: .right)

        await model.choose(third, on: .right)

        #expect(model.panel(.right) == second && model.holds(.right).map(\.id) == [shown])
        #expect(model.pick(.right) == shown && model.failure != nil)
    }

    @Test func linksKeepTheirNumberWhenTheInstanceSortsItsAnswer() {
        let ids = (1...4).map { UUID(uuidString: "7E000000-0000-4000-8000-00000000000\($0)")! }
        let first = HoldLinkPair(a: ids[2], b: ids[3])
        let later = HoldLinkPair(a: ids[0], b: ids[1])
        // The instance answers sorted by hold id: the later link comes first there.
        let merged = PanelLinkModel.merged(known: [first], fresh: [later, HoldLinkPair(a: ids[3], b: ids[2])])
        #expect(merged == [first, later])
        #expect(PanelLinkModel.merged(known: merged, fresh: [later]) == [later])
    }

    @Test func theStubsDefaultIsTheServersCentrePanel() {
        let cells = [LinkedHoldCell(col: 1, row: 0), LinkedHoldCell(col: 0, row: 0)]
        #expect(StubWallAdminService.centre(cells) == LinkedHoldCell(col: 0, row: 0))
        #expect(StubWallAdminService.centre([.init(col: 0, row: 1), .init(col: 1, row: 0)]) == LinkedHoldCell(col: 1, row: 0))
        #expect(StubWallAdminService.centre([]) == nil)
    }
}
