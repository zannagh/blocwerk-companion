import Foundation
import Testing
@testable import Blocwerk

/// The rest of the inventory page: the holds without a product, the empty wall, what this iPhone saved, and update
/// mode. The grouping cases are the web's `HoldInventoryTests`.
@MainActor
struct HoldInventoryRestTests {
    private typealias Support = HoldInventorySupport

    /// A source whose instance cannot be reached and that saved nothing.
    private struct UnreachableSource: WallDataSource {
        let cacheIdentity = "inventory-tests-unreachable"

        func wallSummaries() async throws -> [WallSummary] {
            []
        }

        func wall(_ id: UUID) async throws -> WallData {
            throw URLError(.notConnectedToInternet)
        }

        func image(wallId: UUID, sha: String, width: Int) async throws -> Data {
            throw URLError(.notConnectedToInternet)
        }
    }

    private let jug = Support.jug
    private let pinch = Support.pinch
    private let centre = Support.centre
    private let right = Support.right

    private func data(_ holds: [(HoldsDocumentProduct?, WallDocumentPanel?)], wall: WallDocument? = nil) -> WallData {
        WallData(
            wall: wall ?? Support.wall([centre, right]), holds: Support.document(holds), boulders: nil, comments: nil,
            mine: .none)
    }

    @Test func theHoldsWithoutAProductAreTheRestWithTheirPanels() {
        let inventory = HoldInventory(
            holds: Support.document([(jug, centre), (nil, right), (nil, right), (nil, nil), (jug, right)]),
            panels: [centre, right])

        #expect(inventory.unassigned?.count == 3)
        #expect(inventory.unassigned?.panels == [
            HoldInventoryPanelCount(panel: "Right panel", count: 2),
            HoldInventoryPanelCount(panel: "Not on a photo", count: 1)
        ])
        #expect(inventory.holdCount == 5 && inventory.groups.map(\.count) == [2])
        // The totals line counts what the rows show: the products' holds and the rest.
        #expect(inventory.groups.map(\.count).reduce(0, +) + (inventory.unassigned?.count ?? 0) == inventory.holdCount)
        #expect(HoldInventoryText.totals(inventory) == "5 holds · 1 product · 1 manufacturer")
        #expect(HoldInventory(holds: Support.document([(jug, centre)]), panels: [centre]).unassigned == nil)
    }

    @Test func aHoldNamingAProductTheDocumentDoesNotListCountsAsWithoutAProduct() {
        var document = Support.document([(jug, centre)])
        document.products = []

        let inventory = HoldInventory(holds: document, panels: [centre])

        #expect(inventory.groups.isEmpty && inventory.unassigned?.count == 1)
    }

    @Test func aWallWithoutHoldsIsEmptyAndOneWithoutProductsHasOnlyTheRest() {
        #expect(HoldInventory(holds: nil, panels: nil).isEmpty)
        #expect(HoldInventory(holds: Support.document([]), panels: [centre]).isEmpty)

        let none = HoldInventory(holds: Support.document([(nil, centre), (nil, centre)]), panels: [centre])
        #expect(!none.isEmpty && none.productCount == 0 && none.unassigned?.count == 2)
        #expect(none.unassigned?.panels == [])
        // A kept hold is on no list, so a wall of kept holds only is empty.
        let kept = HoldsDocument(v: 1, wallId: UUID(), generation: 0, holds: [Support.hold(nil, on: centre, kept: true)])
        #expect(HoldInventory(holds: kept, panels: [centre]).isEmpty)
    }

    @Test func theRestIsShownOnlyWithAllManufacturers() {
        let model = HoldInventoryModel(wallId: UUID())
        model.show(data([(jug, centre), (pinch, centre), (nil, right)]))

        #expect(model.shownUnassigned?.count == 1)
        model.manufacturer = "Kilter"
        #expect(model.shownUnassigned == nil && model.shown.map(\.product) == [pinch])
    }

    @Test func theWordsOfTheRestAndOfAnEmptyWall() {
        let rest = HoldInventoryUnassigned(count: 3, panels: [HoldInventoryPanelCount(panel: "Right panel", count: 3)])

        #expect(HoldInventoryText.label(rest) == "No product yet, 3 holds, Right panel 3")
        #expect(HoldInventoryText.label(HoldInventoryUnassigned(count: 1, panels: [])) == "No product yet, 1 hold")
        #expect(HoldInventoryText.empty == "This wall has no holds yet.")
    }

    @Test func itShowsWhatThisDeviceSavedAndSaysHowOldItIs() async {
        let saved = Date(timeIntervalSince1970: 1_800_000_000)
        let model = HoldInventoryModel(wallId: UUID())

        await model.load(from: PanelWallSource(document: Support.wall([centre]), savedAt: saved))

        guard case .loaded(let inventory) = model.state else {
            Issue.record("expected the saved wall")
            return
        }
        #expect(model.savedAt == saved && model.wallName == "Attic" && model.isLoaded)
        // The saved wall has no holds document: an empty inventory, not a failure.
        #expect(inventory.isEmpty)
    }

    @Test func aReloadThatFailsKeepsWhatIsShownAndAFirstLoadSaysWhy() async {
        let model = HoldInventoryModel(wallId: UUID())
        model.show(data([(jug, centre)]))

        await model.load(from: UnreachableSource())
        #expect(model.shown.map(\.product) == [jug])

        let fresh = HoldInventoryModel(wallId: UUID())
        await fresh.load(from: UnreachableSource())
        guard case .failed = fresh.state else {
            Issue.record("expected a failure")
            return
        }
        #expect(!fresh.isLoaded)
    }

    @Test func updateModeHidesTheInventoryAsItHidesTheWall() {
        let admin = UUID()
        var wall = Support.wall([centre])
        wall.underMaintenance = true
        wall.maintenanceByUserId = admin
        let model = HoldInventoryModel(wallId: UUID())
        model.show(data([(jug, centre)], wall: wall))

        #expect(model.wall.map { WallUpdateMode.hides($0, readerId: UUID()) } == true)
        #expect(model.wall.map { WallUpdateMode.hides($0, readerId: nil) } == true)
        #expect(model.wall.map { WallUpdateMode.hides($0, readerId: admin) } == false)
    }

    @Test func theTotalsCountTheWholeWallWhileAManufacturerIsChosenAsOnTheWeb() {
        let model = HoldInventoryModel(wallId: UUID())
        model.show(data([(jug, centre), (jug, right), (pinch, centre), (nil, right)]))
        model.manufacturer = "Kilter"

        guard case .loaded(let inventory) = model.state else {
            Issue.record("expected the inventory")
            return
        }
        #expect(model.shown.map(\.count) == [1] && model.shownUnassigned == nil)
        #expect(HoldInventoryText.totals(inventory) == "4 holds · 2 products · 2 manufacturers")
    }

    @Test func aWallWithoutAHoldsDocumentIsAnEmptyInventory() {
        let model = HoldInventoryModel(wallId: UUID())
        model.show(WallData(wall: Support.wall([centre, right]), holds: nil, boulders: nil, comments: nil, mine: .none))

        guard case .loaded(let inventory) = model.state else {
            Issue.record("expected the inventory")
            return
        }
        #expect(inventory.isEmpty && inventory.unassigned == nil && model.shown.isEmpty && model.savedAt == nil)
    }

    @Test func aFailedReloadKeepsTheDataAndSaysWhenItWasRead() async {
        let read = Date(timeIntervalSince1970: 1_800_000_000)
        let model = HoldInventoryModel(wallId: UUID()) { read }
        model.show(data([(jug, centre)]))
        #expect(model.savedAt == nil)

        await model.load(from: UnreachableSource())

        #expect(model.shown.map(\.product) == [jug])
        #expect(model.savedAt == read)
        // The next good read is fresh again.
        model.show(data([(jug, centre)]))
        #expect(model.savedAt == nil)
    }

    @Test func aFailedReloadOfSavedDataKeepsItsOwnDate() async {
        let saved = Date(timeIntervalSince1970: 1_700_000_000)
        let model = HoldInventoryModel(wallId: UUID()) { Date(timeIntervalSince1970: 1_800_000_000) }
        await model.load(from: PanelWallSource(document: Support.wall([centre]), savedAt: saved))

        await model.load(from: UnreachableSource())

        #expect(model.savedAt == saved && model.isLoaded)
    }

    @Test func aFilterLeftWithoutAPickerIsCleared() {
        let model = HoldInventoryModel(wallId: UUID())
        model.show(data([(jug, centre), (pinch, centre), (nil, right)]))
        model.manufacturer = "Kilter"

        // A live update leaves one manufacturer, the chosen one: the picker goes, so the filter must too.
        model.show(data([(pinch, centre), (nil, right)]))
        #expect(model.manufacturer.isEmpty && model.shownUnassigned?.count == 1)

        // And one that is no longer listed.
        model.show(data([(jug, centre), (pinch, centre)]))
        model.manufacturer = "Kilter"
        model.show(data([(jug, centre), (Support.crimp, centre), (nil, right)]))
        #expect(model.manufacturer.isEmpty && model.shownUnassigned?.count == 1)

        // One still offered among several is kept, whatever its case.
        model.show(data([(jug, centre), (pinch, centre)]))
        model.manufacturer = "kilter"
        model.show(data([(jug, right), (pinch, right), (nil, right)]))
        #expect(model.manufacturer == "kilter" && model.shown.map(\.product) == [pinch])
    }

    @Test func anOlderServersSettingsAreKeptWhenReadingThemFails() async {
        let on = WallSettings(
            name: "W", description: nil, angle: 0, underMaintenance: true, myRole: .member, ownerId: UUID(), photoSha: nil,
            panelCount: 0, allowAnonymousKiosk: false, allowKioskKeyboardShortcuts: false, underMaintenanceByMe: false)
        let older = Support.wall([centre])
        var newer = older
        newer.underMaintenance = false

        // An older server: the settings are read, and a failed read keeps the last ones, so the wall stays hidden.
        let first = await WallUpdateMode.settings(for: older, keeping: nil) { on }
        let afterFailure = await WallUpdateMode.settings(for: older, keeping: first) { throw URLError(.timedOut) }
        let withoutService = await WallUpdateMode.settings(for: older, keeping: first) { nil }
        #expect(first == on && afterFailure == on && withoutService == on)
        #expect(WallUpdateMode.hides(older, readerId: UUID(), settings: afterFailure))
        let neverRead = await WallUpdateMode.settings(for: older, keeping: nil) { throw URLError(.timedOut) }
        #expect(neverRead == nil)

        // A server whose document says update mode: the settings are not read at all.
        let untouched = await WallUpdateMode.settings(for: newer, keeping: nil) {
            Issue.record("the settings must not be read")
            return on
        }
        #expect(untouched == nil)
        let noWall = await WallUpdateMode.settings(for: nil, keeping: first) { nil }
        #expect(noWall == on)
    }
}
