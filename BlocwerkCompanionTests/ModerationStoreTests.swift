import Foundation
import Testing
@testable import Blocwerk

/// The block list and reported items kept per account, and what the screens leave out by them.
@MainActor
struct ModerationStoreTests {
    private let alex = ReportAuthor(id: UUID(), name: "Alex")
    private let folder = FileManager.default.temporaryDirectory.appending(path: "moderation-tests-\(UUID().uuidString)")

    private func store() -> ModerationStore {
        let folder = folder
        let store = ModerationStore { folder.appending(path: "\($0).json") }
        store.open(scope: "instance-account")
        return store
    }

    private func comment(by author: UUID?) -> CommentsDocumentComment {
        CommentsDocumentComment(
            id: UUID(), boulderId: UUID(), author: FeedActor(id: author, name: "Someone", hasAvatar: false, avatarSha: nil),
            text: "Nice", createdAt: .now)
    }

    @Test func aBlockHidesTheirCommentsAtOnceAndIsKept() async throws {
        let store = store()
        let theirs = comment(by: alex.id)
        let other = comment(by: UUID())
        try await store.block(alex, with: FixtureModerationService())
        #expect(store.visible([theirs, other]) == [other])
        let reopened = ModerationStore { [folder] in folder.appending(path: "\($0).json") }
        reopened.open(scope: "instance-account")
        #expect(reopened.isBlocked(alex.id))
    }

    @Test func aFailedBlockShowsThemAgain() async {
        let store = store()
        await #expect(throws: APIError.self) { try await store.block(alex, with: FailingModeration()) }
        #expect(!store.isBlocked(alex.id))
    }

    @Test func anUnblockThatFailsKeepsTheBlock() async throws {
        let store = store()
        try await store.block(alex, with: FixtureModerationService())
        await #expect(throws: APIError.self) { try await store.unblock(alex.id, with: FailingModeration()) }
        #expect(store.isBlocked(alex.id))
        try await store.unblock(alex.id, with: FixtureModerationService())
        #expect(!store.isBlocked(alex.id))
    }

    @Test func aReportHidesTheCommentButNotTheBoulder() async {
        let store = store()
        let reported = comment(by: UUID())
        let comment = ReportModel(target: ReportTarget(kind: .comment, targetId: reported.id, wallId: UUID(), author: alex))
        comment.reason = .offensive
        await comment.send(with: FixtureModerationService(), store: store)
        #expect(comment.step == .sent)
        #expect(store.visible([reported]).isEmpty)
        let boulder = ReportModel(target: ReportTarget(kind: .boulder, targetId: UUID(), wallId: UUID()))
        boulder.reason = .spam
        await boulder.send(with: FixtureModerationService(), store: store)
        #expect(store.reported == [reported.id])
    }

    @Test func alsoBlockBlocksWhomTheReportIsAbout() async {
        let store = store()
        let model = ReportModel(target: ReportTarget(kind: .betaVideo, targetId: UUID(), wallId: UUID(), author: alex))
        model.reason = .violence
        await model.send(with: FixtureModerationService(), store: store)
        await model.blockAuthor(with: FixtureModerationService(), store: store)
        #expect(model.step == .blocked)
        #expect(store.isBlocked(alex.id))
    }

    @Test func aFailedReportSaysWhyAndHidesNothing() async {
        let store = store()
        let id = UUID()
        let model = ReportModel(target: ReportTarget(kind: .comment, targetId: id, wallId: UUID()))
        model.reason = .spam
        await model.send(with: FailingModeration(), store: store)
        #expect(model.step == .compose)
        #expect(model.message == "No.")
        #expect(store.reported.isEmpty)
    }

    @Test func anotherAccountHasItsOwnList() async throws {
        let store = store()
        try await store.block(alex, with: FixtureModerationService())
        store.open(scope: "instance-other")
        #expect(store.blocked.isEmpty)
        store.open(scope: nil)
        #expect(store.blocked.isEmpty)
        store.noteReported(UUID(), in: store.scope)
        #expect(store.reported.isEmpty)
    }

    @Test func aRefreshTakesTheInstancesList() async throws {
        let store = store()
        let service = FixtureModerationService()
        _ = try await service.block(alex.id)
        await store.refresh(from: service)
        #expect(store.blockedIds == [alex.id])
        await store.refresh(from: FailingModeration())
        #expect(store.blockedIds == [alex.id])
        #expect(store.refreshFailure == "No.")
    }

    @Test func blockedPeoplesClipsAndActivityAreLeftOut() async throws {
        let store = store()
        try await store.block(alex, with: FixtureModerationService())
        let video = try JSONDecoder().decode(BetaVideo.self, from: Data("""
            {"id":"\(UUID())","uploadedByUserId":"\(alex.id)","uploaderName":"Alex","createdAt":0,"contentType":"video/mp4",
            "sizeBytes":1,"encodingStatus":"Ready","thumbnailSha":null,"videoUrl":"/v","hlsUrl":null,"thumbnailUrl":null,"mine":false}
            """.utf8))
        #expect(store.visible([video]).isEmpty)
        let entry = ActivityEntry(
            id: UUID(), type: "AttemptLogged", userId: alex.id, userName: "Alex", avatarUrl: nil, boulderId: nil, details: nil,
            timestamp: .now, subjectUserId: nil, subjectUserName: nil)
        #expect(store.visible([entry]).isEmpty)
    }

    @Test func theReadersOwnContentHasNoMenu() {
        let reader = UUID()
        let actions = ModerationActions(readerId: reader, report: { _ in }, block: { _ in }, unblock: { _ in })
        #expect(!actions.offers(for: reader))
        #expect(actions.offers(for: UUID()))
        #expect(actions.offers(for: nil))
    }

    @Test func aBlockAnsweredAfterAnAccountSwitchGoesToTheAccountThatBlocked() async throws {
        let store = store()
        let gate = SlowModeration()
        let blocking = Task { try await store.block(alex, with: gate) }
        await gate.started()
        store.open(scope: "instance-other")
        gate.finish()
        try await blocking.value
        #expect(store.blocked.isEmpty)
        store.open(scope: "instance-account")
        #expect(store.isBlocked(alex.id))
    }

    @Test func aFailedBlockAfterAnAccountSwitchLeavesTheOtherAccountAlone() async throws {
        let store = store()
        let sam = ReportAuthor(id: UUID(), name: "Sam")
        store.open(scope: "instance-other")
        try await store.block(sam, with: FixtureModerationService())
        store.open(scope: "instance-account")
        let gate = SlowModeration(fails: true)
        let blocking = Task { try await store.block(alex, with: gate) }
        await gate.started()
        store.open(scope: "instance-other")
        gate.finish()
        await #expect(throws: APIError.self) { try await blocking.value }
        #expect(store.blockedIds == [sam.id])
        store.open(scope: "instance-account")
        #expect(!store.isBlocked(alex.id))
    }

    @Test func aReportAnsweredAfterAnAccountSwitchHidesTheItemForTheReporterOnly() async {
        let store = store()
        let gate = SlowModeration()
        let id = UUID()
        let model = ReportModel(target: ReportTarget(kind: .comment, targetId: id, wallId: UUID()))
        model.reason = .spam
        let sending = Task { await model.send(with: gate, store: store) }
        await gate.started()
        store.open(scope: "instance-other")
        gate.finish()
        await sending.value
        #expect(store.reported.isEmpty)
        store.open(scope: "instance-account")
        #expect(store.reported == [id])
    }

    @Test func theNoteLimitCountsUtf16UnitsAndKeepsWholeCharacters() {
        let emoji = String(repeating: "🧗", count: 300)
        #expect(ReportBody.length(emoji) == 600)
        let clipped = ReportBody.clipped(emoji)
        #expect(ReportBody.length(clipped) == 500)
        #expect(clipped.allSatisfy { $0 == "🧗" })
        #expect(ReportBody.clipped("short") == "short")
    }

    @Test func withoutAnAccountABlockOrUnblockThrows() async {
        let store = ModerationStore { [folder] in folder.appending(path: "\($0).json") }
        await #expect(throws: ModerationStoreError.noAccount) { try await store.block(alex, with: FixtureModerationService()) }
        await #expect(throws: ModerationStoreError.noAccount) { try await store.unblock(alex.id, with: FixtureModerationService()) }
        #expect(ModerationServices.message(for: ModerationStoreError.noAccount, doing: "block Alex") == "Sign in again to block Alex.")
    }
}

