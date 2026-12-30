import Foundation
import Testing
@testable import Blocwerk

/// Links to a gym, its sections and their boulders, as a notification or a shared address names them.
@MainActor
struct GymLinkTests {
    private let gym = UUID(uuidString: "6B1B0C2E-1111-4A6F-9C11-00000000A001")!
    private let section = UUID(uuidString: "6B1B0C2E-1111-4A6F-9C11-00000000E001")!
    private let boulder = UUID(uuidString: "6B1B0C2E-1111-4A6F-9C11-00000000F001")!
    private let origin = URL(string: "https://blocwerk.app")!

    private func link(_ path: String) -> URL {
        URL(string: "https://blocwerk.app/gyms/\(path)")!
    }

    private func pages(_ path: String) -> [WallRoute]? {
        guard case .pages(let pages, let from) = AppLink.parse(link(path)), from == origin else {
            return nil
        }
        return pages
    }

    @Test func aGymItsSectionAndItsBoulderAreThePagesOfTheApp() {
        #expect(pages("\(gym.uuidString.lowercased())") == [.gym(gym)])
        #expect(pages("\(gym)/sections/\(section)") == [.gym(gym), .gymSection(gymId: gym, sectionId: section)])
        #expect(pages("\(gym)/boulders/\(boulder)")
            == [.gym(gym), .sectionBoulder(gymId: gym, sectionId: nil, boulderId: boulder)])
    }

    @Test func aSectionsLinkMaySayTheBouldersThatStoodThereBefore() {
        let archive = [WallRoute.gym(gym), .gymSection(gymId: gym, sectionId: section, isArchive: true)]
        #expect(pages("\(gym)/sections/\(section)?archive=true") == archive)
        #expect(pages("\(gym)/sections/\(section)?archive=false") == [.gym(gym), .gymSection(gymId: gym, sectionId: section)])
    }

    @Test func theAddressesTheAppGivesOutComeBackAsTheSamePages() {
        for route in [WallRoute.gym(gym), .gymSection(gymId: gym, sectionId: section, isArchive: true),
                      .sectionBoulder(gymId: gym, sectionId: nil, boulderId: boulder), .gymPlan(gym)] {
            let url = URL(string: "https://blocwerk.app\(route.webPath)")!
            guard case .pages(let pages, _) = AppLink.parse(url) else {
                Issue.record("\(url) is no gym link")
                continue
            }
            #expect(pages.last == route)
        }
    }

    @Test func whatOnlyTheWebHasStaysAWebPage() {
        for path in ["create", "suggest", "invitation", "\(gym)/reports", "\(gym)/settings", "\(gym)/walls/create",
                     "\(gym)/sections/\(section)/add", "\(gym)/boulders/\(boulder)/edit", "\(gym)/boulders/7"] {
            #expect(AppLink.parse(link(path)) == .web(link(path)), "\(path)")
        }
        #expect(AppLink.parse(URL(string: "https://blocwerk.app/gyms")!) == nil)
    }

    @Test func aGymOpensAsTheAccountsPagesOnlyWhenSignedInThere() {
        let url = link("\(gym)/boulders/\(boulder)")
        let model = AppLinkModel()
        #expect(model.receive(url, active: origin, known: [], signedIn: true))
        #expect(model.pages == [.gym(gym), .sectionBoulder(gymId: gym, sectionId: nil, boulderId: boulder)])
        #expect(model.webPage == nil)
        let signedOut = AppLinkModel()
        #expect(signedOut.receive(url, active: origin, known: [], signedIn: false))
        #expect(signedOut.pages == nil && signedOut.webPage == nil)
        #expect(signedOut.gymVisit?.gymId == gym)
        let other = AppLinkModel()
        #expect(other.receive(url, active: URL(string: "https://self.example")!, known: [origin], signedIn: true))
        #expect(other.pages == nil && other.webPage?.url == url)
    }

    @Test func aGymOfAnUnknownInstanceIsNotOpened() {
        let model = AppLinkModel()
        let url = URL(string: "https://blocwerk.app.evil.example/gyms/\(gym)")!
        #expect(!model.receive(url, active: origin, known: [], signedIn: true))
        #expect(model.pages == nil && model.webPage == nil)
    }

    @Test func aTappedNotificationAboutAGymOpensItInTheApp() throws {
        let url = try #require(NotificationTap.url(path: "/gyms/\(gym)", instance: "https://blocwerk.app", active: origin, known: [origin]))
        let model = AppLinkModel()
        #expect(model.receive(url, active: origin, known: [origin], signedIn: true))
        #expect(model.pages == [.gym(gym)])
    }

    @Test func onlyWhoRunsAGymIsShownItsReportsAndSettings() {
        var place = Gym(id: gym, name: "Boulder Gym", address: "Munich")
        #expect(place.teamRole == nil)
        place.myRole = "Moderator"
        #expect(place.teamRole == "moderator")
        place.myRole = "Admin"
        place.isHidden = true
        #expect(place.teamRole == "admin")
        place.isOwner = true
        #expect(place.teamRole == "maintainer")
    }
}
