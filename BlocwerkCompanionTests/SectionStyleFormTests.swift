import Foundation
import Testing
@testable import Blocwerk

/// What a boulder is like in the form, for the gym's people and for a climber, and when the form asks at all.
@MainActor
struct SectionStyleFormTests {
    private typealias Samples = SectionStyleSamples

    private nonisolated static let row =
        #"{"id":"6b1b0c2e-1111-4a6f-9c11-00000000f001","name":"Yellow","grade":"6A","holdColor":"yellow","setOn":null,"rule":null,"isTakenDown":false,"myBest":null}"#
    private nonisolated static let tagged =
        #"{"id":"6b1b0c2e-1111-4a6f-9c11-00000000f002","name":"Old","grade":"6A","holdColor":"red","setOn":null,"rule":null,"isTakenDown":false,"myBest":null,"tags":{"styles":[],"holdTypes":[],"votedStyles":[],"votedHoldTypes":[]}}"#

    private nonisolated static func section(_ boulders: String, hasArchive: Bool) -> String {
        #"{"id":"6b1b0c2e-1111-4a6f-9c11-00000000e001","name":"Slab","isClosed":false,"hasArchive":\#(hasArchive),"boulders":[\#(boulders)],"mayAdd":true,"mayManage":false}"#
    }

    private func adding(_ answer: @escaping @Sendable (URLRequest) -> (Int, String)) async -> (SectionBoulderAddModel, URL) {
        let (service, base) = Samples.service(answer)
        let model = SectionBoulderAddModel(gymId: Samples.gym, sectionId: Samples.section, usesFont: true, service: service)
        await model.load()
        return (model, base)
    }

    @Test func theGymsWordGoesAlongOnlyWhenTouchedWithUnknownNamesKept() throws {
        var detail = try Samples.detail()
        detail.tags = SectionTags(styles: ["Slabby", "Technical"])
        var form = SectionBoulderForm(of: detail, usesFont: true)
        form.tagger = .gym
        #expect(form.input()?.styles == nil && form.input()?.holdTypes == nil && !form.tagsAreFull)
        for tag in [Samples.dynamic, Samples.power, Samples.crimp] {
            form.toggle(tag)
        }
        #expect(form.input()?.styles == ["Dynamic", "Power", "Technical", "Slabby"] && form.input()?.holdTypes == ["Crimp"])
        #expect(form.said == nil)
    }

    @Test func aClimberSaysThreeAtMostAndTheNextBoulderStartsEmpty() {
        var form = SectionBoulderForm(usesFont: true)
        form.tagger = .climber
        form.color = "yellow"
        for tag in [Samples.crimp, Samples.power, Samples.dynamic, Samples.technical] {
            form.toggle(tag)
        }
        #expect(form.tagsAreFull && form.said == SectionStyleChoice([Samples.dynamic, Samples.power, Samples.crimp]))
        #expect(form.input()?.styles == nil)
        form.toggle(Samples.crimp)
        #expect(!form.tagsAreFull)
        form.next()
        #expect(form.tags.isEmpty && form.tagger == .climber)
    }

    @Test func aClimbersVoteThatFailsAfterTheAddIsSaidAndTheBoulderStays() async throws {
        let (model, base) = await adding { request in
            switch request.httpMethod {
            case "POST": (200, Self.row)
            case "PUT": (500, "")
            default: (200, Self.section(Self.tagged, hasArchive: false))
            }
        }
        #expect(model.form.tagger == .climber)
        model.form.color = "yellow"
        model.form.pick(grade: "6A")
        model.form.toggle(Samples.dynamic)
        #expect(await model.add() != nil)
        #expect(model.added.count == 1 && model.form.tags.isEmpty)
        #expect(model.error == "Added, but what it is like was not saved. You can say it on its page.")
        let put = try #require(StubURLProtocol.recorded(for: base).last)
        #expect(put.url?.path().hasSuffix("/boulders/6b1b0c2e-1111-4a6f-9c11-00000000f001/styles") == true)
    }

    @Test(arguments: [(true, true), (false, false)])
    func anEmptySectionAsksItsArchiveWhetherThereAreStyles(hasArchive: Bool, asks: Bool) async {
        let (model, base) = await adding { request in
            (200, request.url!.absoluteString.contains("archived=true")
                ? Self.section(Self.tagged, hasArchive: true) : Self.section("", hasArchive: hasArchive))
        }
        #expect((model.form.tagger == .climber) == asks)
        #expect(StubURLProtocol.recorded(for: base).count == (asks ? 2 : 1))
    }

    @Test func anOlderInstanceIsAskedForNothing() async {
        let (model, _) = await adding { _ in (200, Self.section(Self.row, hasArchive: false)) }
        #expect(model.section != nil && model.form.tagger == nil)
    }
}
