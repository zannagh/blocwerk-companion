import Foundation
import Testing
@testable import Blocwerk

/// The notice before the first use of Wall Training.
@MainActor
struct TrainingNoticeTests {
    private let service = FakeWallTrainingService()

    private static func notice(_ version: Int) -> TrainingNotice {
        TrainingNotice(version: version, title: "Before", sections: [TrainingNoticeSection(heading: "Why", text: "Because.")])
    }

    private func model(_ version: Int = 1) async -> WallTrainingListModel {
        service.state.withLock { $0.notice = Self.notice(version) }
        let model = WallTrainingListModel(service: service)
        await model.load()
        return model
    }

    @Test func notNowSendsNothingAndAddsNoPhoto() async {
        let model = await model()
        // "Not now" only closes the sheet: nothing is called.
        #expect(model.notice?.version == 1 && !model.canUpload)
        #expect(await model.upload(Data([1])) == nil)
        #expect(service.state.withLock { $0.read.isEmpty && $0.uploads == 0 })
    }

    @Test func afterNotNowItIsNotAskedAgainInThisVisit() async {
        let model = await model()
        #expect(model.asksForNotice())
        // Back from a photo the list is read again.
        await model.load()
        #expect(!model.asksForNotice() && model.notice != nil)
    }

    @Test func anUploadRefusedForANewNoticeShowsIt() async {
        let model = WallTrainingListModel(service: service)
        await model.load()
        service.state.withLock { $0.notice = Self.notice(2) }
        #expect(await model.upload(Data([1])) == nil)
        #expect(model.notice?.version == 2 && !model.canUpload)
        #expect(model.failure == TrainingText.noticeChanged)
    }

    @Test func readingItOnceAllowsPhotos() async {
        let model = await model()
        #expect(await model.readNotice(version: 1))
        #expect(model.notice == nil && model.canUpload && model.failure == nil)
        #expect(service.state.withLock { $0.read } == [1])
    }

    @Test func aChangedNoticeIsShownAgain() async {
        let model = await model()
        service.state.withLock { $0.notice = Self.notice(2) }
        #expect(await !model.readNotice(version: 1))
        #expect(model.notice?.version == 2 && !model.canUpload)
        #expect(model.failure == "The notice has changed.")
        #expect(await model.readNotice(version: 2))
        #expect(model.canUpload && service.state.withLock { $0.read } == [1, 2])
    }

    @Test func onlyTheShownVersionIsAccepted() async {
        let model = await model(2)
        #expect(await !model.readNotice(version: 1))
        #expect(service.state.withLock { $0.read.isEmpty } && model.notice?.version == 2)
    }

    @Test func aStoredReadWhoseAnswerIsLostCounts() async {
        let model = await model()
        service.state.withLock { $0.losesReadAnswer = true }
        #expect(await model.readNotice(version: 1))
        #expect(model.notice == nil && model.canUpload && model.failure == nil)
    }

    @Test func aReadThatDidNotArriveKeepsTheText() async {
        let model = await model()
        service.state.withLock { $0.failsRead = true }
        #expect(await !model.readNotice(version: 1))
        #expect(model.notice?.version == 1 && model.failure != nil && !model.isReadingNotice)
    }

    @Test func whoMayAddNothingIsNotAsked() async {
        service.state.withLock { ($0.enabled, $0.projects) = (false, [FakeWallTrainingService.project(UUID())]) }
        let model = await model()
        #expect(model.notice == nil && !model.canUpload)
    }

    @Test func untilItIsReadAProjectIsLookedAtAndDeletedOnly() async {
        let id = UUID()
        service.state.withLock { $0.projects = [FakeWallTrainingService.project(id)] }
        let project = WallTrainingProjectModel(id: id, isEnabled: true, needsNotice: true, service: service)
        await project.load()
        #expect(project.project != nil && !project.isEditable && !project.canEditAgain)
        await project.delete()
        #expect(project.isDeleted)
    }

    @Test func theOverviewReadsWithAndWithoutANotice() throws {
        let read = { (extra: String) in
            try DocumentDecoder.decode(TrainingOverview.self, from: Data("""
                {"visible":true,"enabled":true,"usage":null,"projects":[]\(extra)}
                """.utf8))
        }
        #expect(try read("").notice == nil && read(#","notice":null"#).notice == nil)
        let sent = #","notice":{"version":3,"title":"T","sections":[{"heading":"H","text":"X"}]}"#
        #expect(try read(sent).notice?.version == 3)
    }
}
