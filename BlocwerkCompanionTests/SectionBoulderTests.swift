import Foundation
import Testing
@testable import Blocwerk

/// A boulder of a gym's section: what the instance sends, when a row opens it, and what its page says.
@MainActor
struct SectionBoulderTests {
    private nonisolated static let gym = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000a001")!
    private nonisolated static let section = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000e001")!
    private nonisolated static let boulder = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000f001")!
    private nonisolated static let gymPath = "/api/v1/gyms/6b1b0c2e-1111-4a6f-9c11-00000000a001"

    private nonisolated static func detail(
        shownAs: String = "Named", takenDown: Bool = false, closed: Bool = false, mayTakePart: Bool = true,
        archived: Bool = false
    ) -> String {
        #"{"id":"6b1b0c2e-1111-4a6f-9c11-00000000f001","gymId":"6b1b0c2e-1111-4a6f-9c11-00000000a001","gymName":"Gym","sectionId":"6b1b0c2e-1111-4a6f-9c11-00000000e001","sectionName":"Slab","isSectionClosed":\#(closed),"name":"Yellow","grade":null,"holdColor":"yellow","setOn":"2026-12-04","rule":null,"isArchived":\#(archived),"isTakenDown":\#(takenDown),"addedBy":null,"addedByMe":false,"mayTakePart":\#(mayTakePart),"mayModerate":false,"shownAs":"\#(shownAs)","rating":{"average":4.5,"count":2,"mine":null},"logs":[{"id":"6b1b0c2e-1111-4a6f-9c11-00000000a101","type":"Send","timestamp":"2026-12-04T18:30:00.1234567+00:00","timeIsWallClock":true,"laps":null}]}"#
    }

    private nonisolated static let list =
        #"{"id":"6b1b0c2e-1111-4a6f-9c11-00000000e001","name":"Slab","isClosed":false,"hasArchive":false,"boulders":[{"id":"6b1b0c2e-1111-4a6f-9c11-00000000f001","name":"Yellow","grade":null,"holdColor":null,"setOn":null,"rule":null,"isTakenDown":false,"myBest":null}]}"#

    private func service(_ answer: @escaping @Sendable (URL) -> (Int, String)) -> (APIGymService, URL) {
        let (session, base) = StubURLProtocol.session { request in
            let (status, text) = answer(request.url!)
            return (status, Data(text.utf8))
        }
        return (APIGymService(client: APIClient(baseURL: base, session: session)), base)
    }

    private func decoded(_ text: String) throws -> SectionBoulderDetail {
        try DocumentDecoder.decode(SectionBoulderDetail.self, from: Data(text.utf8))
    }

    @Test func theDetailAndItsCommentsAreRead() async throws {
        let (service, base) = service { url in
            url.path().hasSuffix("/comments")
                ? (200, #"{"comments":[{"id":"6b1b0c2e-1111-4a6f-9c11-00000000d001","boulderId":"6b1b0c2e-1111-4a6f-9c11-00000000f001","author":{"id":null,"name":"Quiet Otter","hasAvatar":false,"avatarSha":null},"text":"Hi","createdAt":"2026-12-04T18:30:00+00:00"}],"total":1}"#)
                : (200, Self.detail(shownAs: "SomethingNew"))
        }
        let model = SectionBoulderModel(gymId: Self.gym, boulderId: Self.boulder, service: service)
        #expect(await model.load() == .all)
        #expect(model.detail?.grade == nil && model.detail?.shownAs == .unknown && model.detail?.shownAs.hint == nil)
        #expect(model.detail?.logs.first?.type == .send && model.comments?.map(\.text) == ["Hi"])
        let asked = StubURLProtocol.recorded(for: base).compactMap(\.url)
        let path = "\(Self.gymPath)/boulders/6b1b0c2e-1111-4a6f-9c11-00000000f001"
        #expect(asked.contains { $0.path() == path })
        #expect(asked.contains { $0.path() == "\(path)/comments" && $0.query() == "limit=500" })
    }

    @Test func aBoulderThatIsNotThereIsMissing() async {
        let (service, _) = service { _ in (404, "") }
        let model = SectionBoulderModel(gymId: Self.gym, boulderId: Self.boulder, service: service)
        #expect(await model.load() == .nothing)
        #expect(model.isMissing && model.error == nil && model.detail == nil)
    }

    @Test func aLaterErrorKeepsWhatIsShown() async {
        let failing = Recorder<Bool>()
        let (service, _) = service { url in
            url.path().hasSuffix("/comments") ? (200, #"{"comments":[],"total":0}"#)
                : failing.all.isEmpty ? (200, Self.detail()) : (500, "")
        }
        let model = SectionBoulderModel(gymId: Self.gym, boulderId: Self.boulder, service: service)
        #expect(await model.load() == .all)
        _ = failing.add(true)
        #expect(await model.load() == .nothing)
        #expect(model.detail?.name == "Yellow" && model.error != nil && !model.isMissing)
    }

    @Test func aBoulderReadWithoutItsCommentsStillBringsTheLogs() async {
        let (service, _) = service { url in
            url.path().hasSuffix("/comments") ? (500, "") : (200, Self.detail())
        }
        let model = SectionBoulderModel(gymId: Self.gym, boulderId: Self.boulder, service: service)
        #expect(await model.load() == .boulderOnly)
        #expect(model.detail?.logs.count == 1 && model.comments == nil && model.error != nil)
    }

    @Test(arguments: [(404, false), (200, true), (500, true)])
    func aRowOpensTheBoulderUnlessTheInstanceHasNoPageForIt(status: Int, opens: Bool) async {
        let (service, _) = service { url in
            url.path().hasSuffix("/boulders") ? (200, Self.list) : (status, status == 200 ? Self.detail() : "")
        }
        let model = SectionPageModel(gymId: Self.gym, sectionId: Self.section, isArchive: false, service: service)
        await model.load()
        #expect(model.section?.boulders.count == 1 && model.opensBoulders == opens)
    }

    @Test(arguments: [404, 200])
    func onlyAnInstanceThatAnsweredIsNotAskedAgain(status: Int) async {
        let (service, base) = service { url in
            url.path().hasSuffix("/boulders") ? (200, Self.list) : (status, status == 200 ? Self.detail() : "")
        }
        let model = SectionPageModel(gymId: Self.gym, sectionId: Self.section, isArchive: false, service: service)
        await model.load()
        await model.load()
        let asked = StubURLProtocol.recorded(for: base).filter { $0.url?.path().hasSuffix("f001") == true }
        #expect(asked.count == (status == 200 ? 1 : 2))
    }

    @Test func theFirstNoteThatAppliesIsShown() throws {
        func note(_ text: String, agree: Bool = false) throws -> SectionBoulderNote? {
            SectionBoulderNote.of(try decoded(text), mustAgreeToTerms: agree)
        }
        let down = SectionBoulderNote.text("This boulder was taken down. Only the gym's team and whoever added it see it.")
        let closed = SectionBoulderNote.text("This section is closed. Its boulders stay here to look at.")
        #expect(try note(Self.detail(takenDown: true, closed: true, mayTakePart: false), agree: true) == down)
        #expect(try note(Self.detail(closed: true, mayTakePart: false), agree: true) == closed)
        #expect(try note(Self.detail(mayTakePart: false, archived: true), agree: true) == .agreeToRules)
        #expect(try note(Self.detail(mayTakePart: false, archived: true)) == .text("You can't add anything here right now."))
        #expect(try note(Self.detail(archived: true)) == .text("This boulder is gone from the wall. You can still log it."))
        #expect(try note(Self.detail()) == nil)
    }

    @Test func aPickedTimeStandsAsItIsAndAnInstantFollowsThePhone() throws {
        let at = try #require(DocumentDecoder.parseDate("2026-12-04T18:30:00+00:00"))
        let zone = try #require(TimeZone(secondsFromGMT: 2 * 3600))
        #expect(SectionLogRow(id: UUID(), type: .send, at: at, timeIsWallClock: true).time(in: zone) == "Dec 4, 18:30")
        #expect(SectionLogRow(id: UUID(), type: .send, at: at).time(in: zone) == "Dec 4, 20:30")
    }

    @Test func aReportInAGymNamesNoWall() throws {
        let target = ReportTarget(kind: .boulder, targetId: Self.boulder, wallId: nil, isInGym: true)
        #expect(target.isReportable)
        #expect(!ReportTarget(kind: .boulder, targetId: Self.boulder, wallId: nil).isReportable)
        let body = try JSONEncoder().encode(ReportBody(target, reason: ReportReason.pickable[0], note: ""))
        #expect(!String(decoding: body, as: UTF8.self).contains("wallId"))
        #expect(BoulderPlace.section(gymId: Self.gym, sectionId: Self.section).reportWallId == nil)
    }

    @Test func aClipOfSomebodyElseNamesNobodyToBlock() {
        func clip(_ uploader: UUID) -> BetaVideo {
            BetaVideo(
                id: UUID(), uploadedByUserId: uploader, uploaderName: "Quiet Otter", createdAt: .now,
                contentType: "video/mp4", sizeBytes: 1, encodingStatus: "Ready", thumbnailSha: nil, videoUrl: "/v",
                hlsUrl: nil, thumbnailUrl: "/v/thumbnail", mine: false)
        }
        #expect(clip(BetaVideo.nobody).uploader == nil)
        #expect(clip(Self.boulder).uploader?.id == Self.boulder)
    }

    @Test func theUploadsAndMarksOfTheBuildBeforeStillLoad() throws {
        let uploads = #"[{"id":"6B1B0C2E-1111-4A6F-9C11-000000000001","target":{"betaVideo":{"wallId":"6B1B0C2E-1111-4A6F-9C11-00000000E001","boulderId":"6B1B0C2E-1111-4A6F-9C11-00000000F001"}},"instance":"i","instanceHost":"blocwerk.app","title":"Beta video","bodyFileName":"a.multipart","boundary":"b","byteCount":5,"state":{"queued":{}},"createdAt":800000000},{"id":"6B1B0C2E-1111-4A6F-9C11-000000000002","target":{"wallPhoto":{"wallId":"6B1B0C2E-1111-4A6F-9C11-00000000E001"}},"instance":"i","instanceHost":"","title":"Photo","bodyFileName":"b.multipart","boundary":"b","byteCount":5,"state":{"uploading":{}},"createdAt":800000000}]"#
        let jobs = try JSONDecoder().decode([UploadJob].self, from: Data(uploads.utf8))
        #expect(jobs.map(\.target) == [.betaVideo(wallId: Self.section, boulderId: Self.boulder), .wallPhoto(wallId: Self.section)])
        let mark = #"{"id":"6B1B0C2E-1111-4A6F-9C11-000000000003","wallId":"6B1B0C2E-1111-4A6F-9C11-00000000E001","boulderId":"6B1B0C2E-1111-4A6F-9C11-00000000F001","action":{"logAttempt":{"type":"Send","requestId":"6B1B0C2E-1111-4A6F-9C11-000000000004","at":800000000}},"createdAt":800000000}"#
        #expect(try JSONDecoder().decode(QueuedMark.self, from: Data(mark.utf8)).boulderId == Self.boulder)
    }

    @Test func aClipInASectionGoesToTheGymsRoute() throws {
        let place = BoulderPlace.section(gymId: Self.gym, sectionId: Self.section)
        let target = place.clipTarget(of: Self.boulder)
        #expect(target.path == "\(Self.gymPath)/boulders/6b1b0c2e-1111-4a6f-9c11-00000000f001/beta-videos")
        #expect(target.wallId == Self.section && target.boulderId == Self.boulder && target.isVideo && target.isInGym)
        let stored = try JSONEncoder().encode(target)
        #expect(try JSONDecoder().decode(UploadTarget.self, from: stored) == target)
    }

    @Test func aQueuedLogShowsUntilTheInstanceListsIt() async {
        let queue = MarkQueue(writer: ScriptedMarkWriter([]), file: nil)
        func rows() -> [SectionLogRow] {
            SectionLogRow.rows(
                logs: [], overlay: queue.activityOverlay(for: Self.boulder), waiting: queue.pending(for: Self.boulder),
                reader: nil)
        }
        let action = MarkAction.logAttempt(type: .flash, requestId: UUID(), at: .now, laps: nil)
        queue.add(QueuedMark(wallId: Self.section, boulderId: Self.boulder, action: action))
        #expect(rows().map(\.isWaiting) == [true])
        await queue.settle()
        #expect(rows().map(\.isWaiting) == [false] && rows().first?.type == .flash)
        queue.listed(Self.boulder, readStartedAt: .now.addingTimeInterval(1))
        #expect(rows().isEmpty)
    }
}
