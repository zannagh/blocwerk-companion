import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct AppLinkTests {
    private let wall = UUID(uuidString: "5C97D764-DE30-4729-876A-057113711C6A")!
    private let boulder = UUID(uuidString: "6B1B0C2E-1111-4A6F-9C11-000000000101")!
    private let origin = URL(string: "https://blocwerk.app")!
    private let token = "AbCdEfGhIjKlMnOpQrStUvWxYz0123456789-_abcde"

    @Test func parsesTheAssociatedPaths() {
        #expect(AppLink.parse(URL(string: "https://blocwerk.app/visit/\(token)")!) == .visit(token: token, origin: origin))
        #expect(AppLink.parse(URL(string: "https://blocwerk.app/walls/\(wall.uuidString.lowercased())")!)
            == .wall(wallId: wall, boulderId: nil, origin: origin))
        #expect(AppLink.parse(URL(string: "https://blocwerk.app/walls/\(wall)/boulders/\(boulder)")!)
            == .wall(wallId: wall, boulderId: boulder, origin: origin))
        let shared = URL(string: "https://blocwerk.app/walls/\(wall)/shared/tok123")!
        #expect(AppLink.parse(shared) == .web(shared))
        let lookOver = URL(string: "https://blocwerk.app/walls/\(wall)/look-over")!
        #expect(AppLink.parse(lookOver) == .web(lookOver))
    }

    @Test func refusesWhatIsNotOneOfThem() {
        #expect(AppLink.parse(URL(string: "http://blocwerk.app/walls/\(wall)")!) == nil)
        #expect(AppLink.parse(URL(string: "https://blocwerk.app/join/abcdefgh123")!) == nil)
        #expect(AppLink.parse(URL(string: "https://blocwerk.app/walls")!) == nil)
        #expect(AppLink.parse(URL(string: "https://blocwerk.app/visit/short")!) == nil)
        #expect(AppLink.parse(URL(string: "https://blocwerk.app/visit/\(token)/start")!) == nil)
        #expect(AppLink.parse(URL(string: "blocwerk-companion://join/abcdefgh123")!) == nil)
    }

    @Test func aWallOpensNativelyOnlyWhenSignedInThere() {
        let model = AppLinkModel()
        let url = URL(string: "https://blocwerk.app/walls/\(wall)/boulders/\(boulder)")!
        #expect(model.receive(url, active: URL(string: "https://blocwerk.app/")!, known: [], signedIn: true))
        #expect(model.wallRequest?.routes == [.wall(wall), .boulder(wallId: wall, boulderId: boulder)])
        let other = AppLinkModel()
        other.receive(url, active: URL(string: "https://experimental.blocwerk.app")!, known: [origin], signedIn: true)
        #expect(other.wallRequest == nil)
        #expect(other.webPage?.url == url)
        let signedOut = AppLinkModel()
        signedOut.receive(url, active: origin, known: [], signedIn: false)
        #expect(signedOut.webPage?.url == url)
    }

    @Test func aVisitCarriesTheKeyOnlyOnTheActiveInstance() {
        let model = AppLinkModel()
        model.receive(URL(string: "https://blocwerk.app/visit/\(token)")!, active: origin, known: [], signedIn: true)
        #expect(model.visit == VisitLink(token: token, origin: origin, instance: origin))
        let other = URL(string: "https://experimental.blocwerk.app")!
        model.receive(URL(string: "https://blocwerk.app/visit/\(token)")!, active: other, known: [origin], signedIn: true)
        // Another instance is active: the link still belongs to its own known instance, whose key it will carry.
        #expect(model.visit?.instance == origin)
        #expect(!model.receive(URL(string: "https://blocwerk.app/join/abcdefgh123")!, active: origin, known: [], signedIn: true))
    }

    @Test func aLinkToAnUnknownInstanceIsNotOpened() {
        let model = AppLinkModel()
        let url = URL(string: "https://evil.example/walls/\(wall)")!
        #expect(!model.receive(url, active: origin, known: [URL(string: "https://experimental.blocwerk.app")!], signedIn: true))
        #expect(model.webPage == nil)
        #expect(model.wallRequest == nil)
        let port = URL(string: "https://blocwerk.app:8443/walls/\(wall)")!
        #expect(!model.receive(port, active: origin, known: [], signedIn: true))
    }

    @Test func aClaimIsKeptPerTokenUnderItsHash() throws {
        let defaults = try #require(UserDefaults(suiteName: "visit-claims-\(UUID().uuidString)"))
        let claims = VisitClaims(defaults: defaults)
        let first = claims.claim(for: token)
        #expect(claims.claim(for: token) == first)
        #expect(claims.claim(for: token + "x") != first)
        #expect(!VisitClaims.key(for: token).contains(token))
    }
}
