import Foundation
import Testing
@testable import Blocwerk

/// "Settle all" for unsure links, offered only where the instance takes it (app API 1.22).
struct LookOverUnsureLinkTests {
    private typealias Make = LookOverFindingMaking

    private let findings = [Make.finding(.unsureLink), Make.finding(.unsureLink)]

    @Test func itIsOfferedFromApi122() throws {
        let oldest = ContractVersion(major: 1, minor: 0)
        #expect(!ServedContract(current: ContractVersion(major: 1, minor: 20), oldest: oldest).settlesUnsureLinks)
        #expect(ServedContract(current: ContractVersion(major: 1, minor: 22), oldest: oldest).settlesUnsureLinks)
    }

    @Test func withoutItThereIsNoButton() {
        #expect(LookOverGroups.actions(findings).isEmpty)
    }

    @Test func withItOneButtonSendsTheShownLinks() throws {
        let actions = LookOverGroups.actions(findings, unsureLinks: true)
        let action = try #require(actions.first)
        #expect(actions.count == 1 && action.kind == .settle)
        #expect(action.label == "Keep all 2 links: same hold on both photos")
        #expect(action.request.kind == "UnsureLink")
        #expect(action.request.findingIds == findings.map(\.id))
    }

    @Test func theListCarriesItToItsSection() {
        var listing = LookOverListing()
        listing.take(findings)
        #expect(listing.sections(.all).flatMap(\.actions).isEmpty)
        #expect(listing.sections(.all, unsureLinks: true).flatMap(\.actions).count == 1)
    }
}
