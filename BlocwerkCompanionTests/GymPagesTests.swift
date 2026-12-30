import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

/// The pages of a gym: which one shows, what the map's panel stands for, and the list of all sections.
@MainActor
struct GymPagesTests {
    private typealias Samples = GymMapSamples

    private func loaded() async -> GymMapModel {
        let (session, base) = StubURLProtocol.session { _ in (200, Data(Samples.json.utf8)) }
        let model = GymMapModel(gymId: Samples.gym, service: APIGymService(client: APIClient(baseURL: base, session: session)))
        model.sections = Samples.sections
        await model.load()
        model.resize(CGSize(width: 400, height: 600))
        return model
    }

    @Test func theMapOpensFirstAndWithoutOneTheSections() {
        #expect(GymPageTab.shown(nil, hasMap: true) == .map && GymPageTab.shown(nil, hasMap: false) == .sections)
        #expect(GymPageTab.shown(.info, hasMap: false) == .info)
        #expect(GymPageTab.shown(.map, hasMap: false) == .sections, "a map that is gone")
        #expect(GymPageTab.all(hasMap: false) == [.info, .sections] && GymPageTab.all(hasMap: true) == [.info, .map, .sections])
    }

    @Test func thePanelComesWithATapAndGoesWithADragDown() async {
        let model = await loaded()
        #expect(!model.hasCard && model.covered == 0 && model.hasControls)
        model.open(Samples.cave)
        #expect(model.hasCard && model.covered > 0 && !model.hasControls && model.isAway)
        _ = model.tap(model.viewport.screen(CGPoint(x: 2, y: 2)), today: Samples.today)
        #expect(model.tapped != nil)
        model.leaveCard()
        #expect(model.tapped == nil && model.openId == Samples.cave && model.hasCard, "back to its section")
        model.leaveCard()
        #expect(!model.hasCard && model.openId == nil && !model.isAway, "the whole floor again")
        model.toggleFiltering()
        model.leaveCard()
        #expect(!model.isFiltering && !model.hasCard)
    }

    @Test func aSectionOpenInTheListLeavesTheMapAlone() async {
        let model = await loaded()
        let whole = model.viewport
        model.open(Samples.cave, inList: true)
        #expect(model.open?.name == "Cave" && !model.hasCard && model.viewport == whole)
        #expect(model.picture(today: Samples.today)?.open == nil)
        model.showOnMap()
        #expect(model.hasCard && model.isAway && model.picture(today: Samples.today)?.open == Samples.cave)
        model.open(Samples.cave, inList: true)
        model.close()
        #expect(!model.isList && model.openId == nil)
    }

    @Test func theListHasAllFloorsOneUnderTheOther() async {
        let model = await loaded()
        #expect(model.listed.map(\.name) == ["Ground", "Up", "Not on the map"])
        #expect(model.listed.map { $0.sections.map(\.name) } == [["Cave"], ["Slab"], ["Board"]])
        #expect(model.listTitle == "3 sections")
        model.narrow(GymMapFilter(colors: ["blue"]))
        #expect(model.listTitle == "1 boulder matches" && model.filterWords == "Blue")
    }

    @Test func floorsHaveShortNamesOrNumbers() {
        #expect(GymMapWords.floorLabels(["Ground floor", "Upper Floor"]) == ["G", "U"])
        #expect(GymMapWords.floorLabels(["Level 1", "Level 2"]) == ["L1", "L2"])
        #expect(GymMapWords.floorLabels(["Upper hall", "Upper house"]) == ["1", "2"])
        #expect(GymMapWords.floorLabels([" ", "Roof"]) == ["1", "2"])
    }

    @Test func theWayThereNamesTheGymAndItsAddress() {
        let way = GymAddressCard.way(to: "Halle & Co", at: "Weg 3, 80331 Munich")
        #expect(way?.absoluteString.hasPrefix("https://www.google.com/maps/dir/?api=1&destination=Halle%20%26%20Co") == true)
    }

    @Test func itsSectionsPageIsTheWebs() {
        #expect(WallRoute.gymSections(Samples.gym).webPath == WallRoute.gym(Samples.gym).webPath + "/manage-sections")
        #expect(WallRoute.gymSections(Samples.gym).wallId == nil)
    }
}
