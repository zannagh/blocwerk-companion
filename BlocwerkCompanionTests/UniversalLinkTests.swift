import Foundation
import Testing
@testable import Blocwerk

/// What the app does with an https link that iOS hands over for blocwerk.app: only the three associated shapes, with
/// strict ids, and nothing a look-alike address or odd encoding can slip through.
@MainActor
struct UniversalLinkTests {
    private let wall = "5C97D764-DE30-4729-876A-057113711C6A"
    private let token = "AbCdEfGhIjKlMnOpQrStUvWxYz0123456789-_abcde"
    private let official = URL(string: "https://blocwerk.app")!

    private func parsed(_ text: String) -> AppLink? {
        URL(string: text).flatMap(AppLink.parse)
    }

    private func invite(_ text: String) -> InviteLink? {
        URL(string: text).flatMap(InviteLinkParser.parse)
    }

    @Test func eachShapeIsRecognised() {
        #expect(invite("https://blocwerk.app/join/abcdefgh12") == InviteLink(token: "abcdefgh12", host: "blocwerk.app"))
        #expect(parsed("https://blocwerk.app/visit/\(token)") == .visit(token: token, origin: official))
        #expect(parsed("https://blocwerk.app/walls/\(wall)")
            == .wall(wallId: UUID(uuidString: wall)!, boulderId: nil, origin: official))
    }

    @Test func aLookAlikeHostIsNeverTheOfficialInstance() {
        for host in ["blocwerk.app.evil.example", "evil-blocwerk.app"] {
            let origin = AppLink.origin(of: URL(string: "https://\(host)/walls/\(wall)")!)
            #expect(origin != official, "\(host)")
        }
        // Credentials in front of the host: the address reads as blocwerk.app, so it is refused outright.
        #expect(parsed("https://user@blocwerk.app/walls/\(wall)") == nil)
        #expect(parsed("https://evil.example@blocwerk.app/visit/\(token)") == nil)
        #expect(invite("https://user:pw@blocwerk.app/join/abcdefgh12") == nil)
        // The other way round: evil.example is the host.
        #expect(parsed("https://blocwerk.app@evil.example/walls/\(wall)") == nil)
        #expect(invite("https://blocwerk.app@evil.example/join/abcdefgh12") == nil)
    }

    @Test func aLookAlikeIsIgnoredByTheModel() {
        let model = AppLinkModel()
        // A punycode look-alike of the official name is a host of its own.
        let url = URL(string: "https://xn--blocwerk-9ya.app/walls/\(wall)")!
        #expect(!model.receive(url, active: official, known: [], signedIn: true))
        #expect(model.wallRequest == nil && model.webPage == nil)
    }

    @Test func theHostIsComparedInLowerCaseAndWholeOrigin() {
        let model = AppLinkModel()
        let upper = URL(string: "https://BLOCWERK.App/walls/\(wall)")!
        #expect(model.receive(upper, active: official, known: [], signedIn: true))
        #expect(model.wallRequest?.routes == [.wall(UUID(uuidString: wall)!)])
        let dot = URL(string: "https://blocwerk.app./walls/\(wall)")!
        #expect(!AppLinkModel().receive(dot, active: official, known: [], signedIn: true))
        let port = URL(string: "https://blocwerk.app:8443/walls/\(wall)")!
        #expect(!AppLinkModel().receive(port, active: official, known: [], signedIn: true))
        #expect(invite("https://BLOCWERK.app/join/abcdefgh12")?.host == "blocwerk.app")
        #expect(invite("https://blocwerk.app:8443/join/abcdefgh12")?.host == "blocwerk.app:8443")
    }

    @Test func anInviteNamingAnotherPortOrADotIsRefused() {
        let known = [official]
        for text in ["https://blocwerk.app:8443/join/abcdefgh12", "https://blocwerk.app./join/abcdefgh12"] {
            let link = invite(text)!
            guard case .refuse = InviteDecision.decide(for: link, active: official, known: known) else {
                Issue.record("\(text) was not refused")
                continue
            }
        }
        let upper = invite("https://BLOCWERK.APP/join/abcdefgh12")!
        #expect(InviteDecision.decide(for: upper, active: official, known: known) == .join)
    }

    @Test func aVeryLongTokenIsNotAnInvite() {
        let long = String(repeating: "a", count: 201)
        #expect(invite("https://blocwerk.app/join/\(long)") == nil)
        #expect(parsed("https://blocwerk.app/visit/\(long)") == nil)
    }

    @Test func theAppsOwnSchemeCarriesNoHost() {
        #expect(invite("blocwerk-companion://evil.example/join/abcdefgh12") == nil)
        #expect(invite("blocwerk-companion://evil.example/abcdefgh12") == nil)
        #expect(invite("blocwerk-companion://join/abcdefgh12")?.host == nil)
    }

    @Test func aVisitOnAnUnknownHostOrWithExtraPartsIsIgnored() {
        let model = AppLinkModel()
        #expect(!model.receive(URL(string: "https://evil.example/visit/\(token)")!, active: official, known: [], signedIn: true))
        #expect(!model.receive(URL(string: "https://blocwerk.app/visit/\(token)/extra")!, active: official, known: [], signedIn: true))
        #expect(model.visit == nil)
    }

    @Test func aPendingInviteIsForgottenWhenAnotherInstanceIsInUse() {
        let model = JoinWallModel()
        model.receive(URL(string: "https://blocwerk.app/join/abcdefgh12")!, active: official, known: [], signedIn: true)
        model.instanceChanged(to: official)
        #expect(model.pending != nil)
        model.instanceChanged(to: URL(string: "https://self.example")!)
        #expect(model.pending == nil)
    }

    @Test func aPendingInviteExpiresAfterADay() {
        let model = JoinWallModel()
        model.receive(URL(string: "https://blocwerk.app/join/abcdefgh12")!, active: official, known: [], signedIn: true)
        let received = model.pending!.receivedAt
        #expect(model.offered(canJoin: true, now: received.addingTimeInterval(PendingInvite.lifetime - 60)) != nil)
        #expect(model.offered(canJoin: true, now: received.addingTimeInterval(PendingInvite.lifetime + 60)) == nil)
    }

    @Test func anInviteThatSwitchesKeepsItsInstanceAcrossTheSwitch() {
        let other = URL(string: "https://self.example")!
        let model = JoinWallModel()
        model.receive(URL(string: "https://self.example/join/abcdefgh12")!, active: official, known: [other], signedIn: true)
        #expect(model.pending?.switchTo == other)
        model.instanceChanged(to: official)
        #expect(model.pending != nil)
        let after = model.pending!.afterSwitch()
        #expect(after.switchTo == nil && after.origin == other)
        model.pending = after
        model.instanceChanged(to: other)
        #expect(model.pending != nil)
    }

    @Test func aLookAlikeHostIsNotOpenedByTheModel() {
        let model = AppLinkModel()
        for host in ["blocwerk.app.evil.example", "evil.example"] {
            let url = URL(string: "https://\(host)/walls/\(wall)")!
            #expect(!model.receive(url, active: official, known: [], signedIn: true))
        }
        #expect(model.wallRequest == nil && model.webPage == nil && model.visit == nil)
    }

    @Test func httpAndOtherSchemesAreIgnored() {
        #expect(parsed("http://blocwerk.app/walls/\(wall)") == nil)
        #expect(invite("http://blocwerk.app/join/abcdefgh12") == nil)
        #expect(parsed("ftp://blocwerk.app/walls/\(wall)") == nil)
    }

    @Test func extraOrEncodedPathPartsAreNotAnInvite() {
        #expect(invite("https://blocwerk.app/x/join/abcdefgh12") == nil)
        #expect(invite("https://blocwerk.app/join/abcdefgh12/extra") == nil)
        #expect(invite("https://blocwerk.app/join/abcdefgh12%2F..%2Fadmin") == nil)
        #expect(invite("https://blocwerk.app/join%2Fabcdefgh12") == nil)
        #expect(invite("https://blocwerk.app/join/short") == nil)
        #expect(parsed("https://blocwerk.app/visit/\(token)%2Fstart") == nil)
        #expect(parsed("https://blocwerk.app/walls%2F\(wall)") == nil)
        #expect(parsed("https://blocwerk.app/walls/not-a-uuid") == nil)
    }

    @Test func queryAndFragmentJunkChangesNothing() {
        #expect(parsed("https://blocwerk.app/walls/\(wall)?next=https://evil.example#x")
            == .wall(wallId: UUID(uuidString: wall)!, boulderId: nil, origin: official))
        #expect(invite("https://blocwerk.app/join/abcdefgh12?redirect=https://evil.example")?.token == "abcdefgh12")
    }

    @Test func aWebPageStaysOnTheLinksOwnAddress() {
        let url = URL(string: "https://blocwerk.app/walls/\(wall)/look-over?url=https://evil.example")!
        let model = AppLinkModel()
        model.receive(url, active: official, known: [], signedIn: true)
        #expect(model.webPage?.url == url)
    }

    @Test func notSignedInOrAnotherInstanceFallsBackToThePage() {
        let url = URL(string: "https://blocwerk.app/walls/\(wall)")!
        let signedOut = AppLinkModel()
        signedOut.receive(url, active: official, known: [], signedIn: false)
        #expect(signedOut.wallRequest == nil && signedOut.webPage?.url == url)
        let other = AppLinkModel()
        other.receive(url, active: URL(string: "https://self.example")!, known: [official], signedIn: true)
        #expect(other.wallRequest == nil && other.webPage?.url == url)
    }

    @Test func anInviteOnlyWaitsForTheMembersYes() {
        let model = JoinWallModel()
        model.receive(URL(string: "https://blocwerk.app/join/abcdefgh12")!, active: official, known: [], signedIn: true)
        #expect(model.pending?.token == "abcdefgh12")
        #expect(!model.isJoining)
        let signedOut = JoinWallModel()
        signedOut.receive(URL(string: "https://blocwerk.app/join/abcdefgh12")!, active: official, known: [], signedIn: false)
        #expect(signedOut.pending?.openedBeforeSignIn == true)
    }
}
