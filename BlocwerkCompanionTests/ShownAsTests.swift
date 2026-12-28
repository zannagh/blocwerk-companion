import Foundation
import Testing
@testable import Blocwerk

/// A profile answer with `extra` fields, as `,"name":value` text.
private func profileJSON(_ extra: String = "") -> Data {
    Data("""
    {"id":"00000000-0000-0000-0000-00000000b10c","name":"Alex","accountName":"Alex","customDisplayName":null,
    "role":"User","memberSince":"2025-01-01T00:00:00+00:00","avatarUrl":null,"homeWallId":null,"gradeScale":"font",
    "notifications":{}\(extra)}
    """.utf8)
}

private func decoded(_ extra: String = "") throws -> MeProfile {
    try DocumentDecoder.decode(MeProfile.self, from: profileJSON(extra))
}

@MainActor
struct ShownAsTests {
    private func json(_ patch: ProfilePatch) throws -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        return String(decoding: try encoder.encode(patch), as: UTF8.self)
    }

    /// A loaded Profile whose instance answers a PATCH with `status` and `answer`.
    private func loaded(holding: String, saving: String = "name", status: Int = 200, answer: String = "") async -> (ProfileViewModel, URL) {
        let stored = profileJSON(#","shownOnPublicWalls":"\#(holding)","shownInGyms":"nothing""#)
        let saved = profileJSON(#","shownOnPublicWalls":"\#(saving)","shownInGyms":"nothing""#)
        let (session, base) = StubURLProtocol.session { request in
            guard request.httpMethod == "PATCH" else {
                return (200, stored)
            }
            return (status, status == 200 ? saved : Data(answer.utf8))
        }
        let model = ProfileViewModel(service: APIProfileService(client: APIClient(baseURL: base, session: session)))
        await model.load()
        return (model, base)
    }

    private func patches(_ base: URL) -> [String] {
        StubURLProtocol.recorded(for: base)
            .filter { $0.httpMethod == "PATCH" }
            .map { String(decoding: $0.httpBody ?? Data(), as: UTF8.self) }
    }

    @Test func readsTheAnswers() throws {
        let profile = try decoded(#","shownOnPublicWalls":"madeUp","shownInGyms":"name""#)
        #expect(profile.shownOnPublicWalls == .madeUp)
        #expect(profile.shownInGyms == .name)
        #expect(profile.publicSharingSection == .account)
    }

    @Test func aMissingOrUnknownAnswerIsNone() throws {
        for extra in ["", #","shownOnPublicWalls":"friends","shownInGyms":null"#] {
            let profile = try decoded(extra)
            #expect(profile.shownOnPublicWalls == nil)
            #expect(profile.shownInGyms == nil)
        }
    }

    /// Release 1.9.0 answers with both switches and neither of the two answers.
    @Test func anInstanceAtOnePointNineKeepsTheSwitch() throws {
        let profile = try decoded(
            #","appleLinked":false,"sharesInfoOnPublicWalls":false,"sharesInfoInGyms":false,"timeZone":null"#)
        #expect(profile.shownOnPublicWalls == nil)
        #expect(profile.shownInGyms == nil)
        #expect(profile.showsSharingSwitch)
        #expect(profile.publicSharingSection == .app)
    }

    @Test func thePatchSendsTheAnswerAlone() throws {
        #expect(try json(ShownAsPlace.publicWalls.patch(.madeUp)) == #"{"shownOnPublicWalls":"madeUp"}"#)
        #expect(try json(ShownAsPlace.gyms.patch(.nothing)) == #"{"shownInGyms":"nothing"}"#)
    }

    @Test func anotherSaveNeverShowsAnAnswerAhead() throws {
        let profile = try decoded(#","shownOnPublicWalls":"nothing","shownInGyms":"madeUp""#)
        let shown = profile.applying(ProfilePatch(shownOnPublicWalls: .name))
        #expect(shown.shownOnPublicWalls == .nothing)
        #expect(shown.shownInGyms == .madeUp)
    }

    @Test func nothingIsSentBeforeSave() async {
        let (model, base) = await loaded(holding: "madeUp")
        model.publicWalls.pick(.name, through: model)
        model.publicWalls.cancel(through: model)
        #expect(model.publicWalls.picked == nil)
        model.publicWalls.pick(.name, through: model)
        #expect(patches(base).isEmpty)
        #expect(model.profile?.shownOnPublicWalls == .madeUp)
        await model.publicWalls.save(through: model)
        #expect(patches(base) == [#"{"shownOnPublicWalls":"name"}"#])
        #expect(model.profile?.shownOnPublicWalls == .name)
        #expect(model.publicWalls.isSaved)
        #expect(model.publicWalls.picked == nil)
    }

    @Test func aFailedSaveKeepsTheAnswerThatHolds() async {
        let (model, _) = await loaded(holding: "madeUp", status: 500)
        model.publicWalls.pick(.nothing, through: model)
        await model.publicWalls.save(through: model)
        #expect(model.profile?.shownOnPublicWalls == .madeUp)
        #expect(!model.publicWalls.isSaved)
        #expect(model.errors[.publicSharing] == "Couldn't save your answer. Please try again.")
    }

    @Test func aRefusedMadeUpNameStaysRefused() async {
        let (model, _) = await loaded(holding: "nothing", status: 400, answer: #"{"message":"No made-up name."}"#)
        #expect(!model.publicWalls.isRefused(.madeUp, holding: .nothing))
        model.publicWalls.pick(.madeUp, through: model)
        await model.publicWalls.save(through: model)
        #expect(model.publicWalls.isRefused(.madeUp, holding: .nothing))
        #expect(model.publicWalls.picked == nil)
        #expect(model.errors[.publicSharing] == "No made-up name.")
        #expect(!model.gyms.isRefused(.madeUp, holding: .nothing))
    }

    @Test func theMadeUpNameIsGoneOnceTheNameShows() {
        let card = ShownAsModel(place: .gyms)
        #expect(card.isRefused(.madeUp, holding: .name))
        #expect(!card.isRefused(.madeUp, holding: .madeUp))
        #expect(!card.isRefused(.nothing, holding: .name))
    }

    @Test func afterTheNameTheMadeUpNameStaysGone() async {
        let (toName, _) = await loaded(holding: "nothing")
        toName.publicWalls.pick(.name, through: toName)
        await toName.publicWalls.save(through: toName)
        #expect(toName.publicWalls.isRefused(.madeUp, holding: .nothing))

        let (fromName, _) = await loaded(holding: "name", saving: "nothing")
        fromName.publicWalls.pick(.nothing, through: fromName)
        await fromName.publicWalls.save(through: fromName)
        #expect(fromName.profile?.shownOnPublicWalls == .nothing)
        #expect(fromName.publicWalls.isRefused(.madeUp, holding: .nothing))
        #expect(!fromName.gyms.isRefused(.madeUp, holding: .nothing))
    }

    @Test func theSwitchesAreTheWebsInItsOrder() {
        #expect(NotificationOption.allCases.map(\.rawValue) == [
            "SessionStarted", "AppOnline", "BoulderAdded", "CommentOnYourBoulder", "SendOnYourBoulder",
            "BetaOnYourBoulder", "GradeVoteOnYourBoulder", "GradeDiscussion", "MemberJoined", "WallModelReady", "WallUpdateReady",
            "ContentReported", "AccessRequested", "GymRequests",
        ])
        #expect(NotificationOption.wallModelReady.title == "A wall's 3D model is ready, or ready to confirm")
        #expect(NotificationOption.gymRequests.title == "Your gym suggestion is answered")
    }
}
