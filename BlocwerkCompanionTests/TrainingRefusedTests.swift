import Foundation
import Testing
@testable import Blocwerk

/// A session the instance refuses for good holds back no other one, is not lost, and the reader is told which one it is.
@MainActor
struct TrainingRefusedTests {
    private let reader = MarkReader(accountId: UUID(), keyTag: "a")
    private let service = SetBySetService()
    private let start = Date(timeIntervalSince1970: 1_800_000_000)
    private let day: TimeInterval = 24 * 3600
    private let store = TrainingDraftStore(
        defaults: UserDefaults(suiteName: "training-refused-\(UUID().uuidString)") ?? .standard)

    private func opened(after seconds: TimeInterval = 0) -> PullupLog {
        let time = start.addingTimeInterval(seconds)
        let log = PullupLog(now: { time }, store: store)
        log.open(for: TrainingSeat(instance: "test", reader: reader))
        return log
    }

    private func addSet(_ reps: Int, to log: PullupLog) {
        (0..<reps).forEach { _ in log.addRep() }
        log.finishSet()
    }

    /// Kept without a connection, `count` sessions a day apart; the keys, the oldest first.
    private func waiting(_ count: Int) -> [UUID] {
        (0..<count).map { index in
            let draft = PullupDraft(
                weight: 0, sets: [index + 1], clientRequestId: UUID(), revision: 1,
                firstSetAt: start.addingTimeInterval(Double(index) * day), lastSetAt: start.addingTimeInterval(Double(index) * day))
            store.save(draft, instance: "test", reader: reader)
            return draft.clientRequestId
        }
    }

    private func refused() -> [StoredTrainingDraft] {
        store.refused(instance: "test", reader: reader)
    }

    @Test(arguments: [.rejected(message: "No."), .status(400), .status(410)] as [APIError])
    func aRefusedSession_DoesNotHoldBackTheOnesAfterIt(refusal: APIError) async {
        let keys = waiting(3)
        service.refuses[keys[0]] = refusal
        let log = opened(after: 10 * day)
        #expect(log.clientRequestId == keys[2])
        await log.autosave(using: service, reader: reader)

        #expect(service.saved[keys[1]] != nil && service.saved[keys[2]] != nil)
        #expect(refused().map(\.id) == [keys[0]] && refused().first?.session?.soFar.sets == 1)
        #expect(store.unsentCount(instance: "test", reader: reader) == 1, "signing out still asks about it")
        #expect(!store.hasDraft(kind: .pullups, instance: "test", reader: reader), "no screen would send it")
        let sends = service.sends.count
        await log.sync.sendWaiting(using: service, reader: reader, except: log.clientRequestId)
        #expect(service.sends.count == sends, "not tried again by itself")
    }

    @Test(arguments: [.status(500), .status(404), .rateLimited(retryAfter: 5), .unauthorized] as [APIError])
    func whatMayWorkLater_StopsTheRestAsBefore(failure: APIError) async {
        let keys = waiting(3)
        keys.forEach { store.settle($0, revision: 0, savedId: UUID(), instance: "test") }
        service.refuses[keys[0]] = failure
        await opened(after: 10 * day).autosave(using: service, reader: reader)
        #expect(service.saved[keys[1]] == nil && service.saved[keys[2]] != nil && refused().isEmpty)
        #expect(store.unsentCount(instance: "test", reader: reader) == 2)
    }

    @Test func aRefusalOfTheSessionOnTheScreen_IsSaid_AndTheOthersStillGo() async {
        let earlier = waiting(1)[0]
        let log = opened(after: 10 * day)
        addSet(5, to: log)
        #expect(log.clientRequestId != earlier)
        service.refuses[log.clientRequestId] = .rejected(message: "Too heavy.")
        await log.autosave(using: service, reader: reader)
        #expect(log.sync.refusal(of: log.progress)?.reason == "Too heavy." && log.sets == [5])
        #expect(service.saved[earlier] != nil)

        await log.finish(using: service, reader: reader)
        #expect(!log.isFinished && log.notice?.contains("Too heavy.") == true)
    }

    @Test func aChange_IsWorthAnotherTry() async {
        let log = opened()
        addSet(5, to: log)
        service.refuses[log.clientRequestId] = .rejected(message: "No.")
        await log.autosave(using: service, reader: reader)
        #expect(refused().count == 1)

        let later = opened(after: 60)
        #expect(later.sets == [5] && later.notice?.contains("No.") == true)
        await later.autosave(using: service, reader: reader)
        #expect(service.sends == [1], "as it is, it is not sent again by itself")
        service.refuses = [:]
        later.stepWeight(by: 2.5)
        #expect(refused().isEmpty)
        await later.autosave(using: service, reader: reader)
        #expect(service.saved[log.clientRequestId]?.additionalWeightKg == 2.5)
        #expect(store.unsentCount(instance: "test", reader: reader) == 0)
    }

    @Test func anOldRefusedSession_LeavesTheScreenToANewOne() async {
        let key = waiting(1)[0]
        store.refuse(key, revision: 1, TrainingRefusal(reason: "No."), instance: "test")
        #expect(opened(after: 60).clientRequestId == key)
        #expect(opened(after: day).sets.isEmpty && refused().count == 1)
    }

    @Test func theReader_CanSendItAgain() async throws {
        let key = waiting(1)[0]
        store.refuse(key, revision: 1, TrainingRefusal(reason: "Too long."), instance: "test")
        let training = RefusedTraining(draft: try #require(refused().first), store: store)
        #expect(training.sentence.contains("pull-up session") && training.sentence.contains("(1 set)"))
        #expect(training.sentence.contains("Too long."))
        // The date as everywhere in the app, also on an iPhone with another region.
        let saved = try #require(training.draft.session?.firstSetAt ?? training.draft.savedAt)
        #expect(training.sentence.contains("session of \(ActivityFormat.formatted(saved, "MMM d, HH:mm")) (1 set)"))

        service.refuses[key] = .rejected(message: "Still too long.")
        let failure = await training.sendAgain(using: service)
        #expect(failure as? TrainingRefusal == TrainingRefusal(reason: "Still too long."))
        #expect(refused().first?.refused == "Still too long.")
        service.refuses = [:]
        let second = await training.sendAgain(using: service)
        #expect(second == nil)
        #expect(service.saved[key]?.repetitions == 1 && store.all(instance: "test").isEmpty)
    }

    @Test func theReader_CanDiscardIt_AlsoWithoutAConnection() async throws {
        let key = waiting(1)[0]
        store.refuse(key, revision: 1, TrainingRefusal(reason: "No."), instance: "test")
        service.failure = APIError.status(500)
        await RefusedTraining(draft: try #require(refused().first), store: store).discard(using: service, reader: reader)
        #expect(refused().isEmpty && store.thrownAway(.pullups, instance: "test", reader: reader) == [key])

        // No training screen is opened again: the app itself tells the instance.
        service.failure = nil
        await RefusedTraining.sendThrownAway(using: service, reader: reader, store: store)
        #expect(service.gone == [key] && store.all(instance: "test").isEmpty)
    }

    /// Kept by the version before: without the reason.
    @Test func aDraftWithoutAReason_IsStillRead() throws {
        let stored = Data(#"{"id":"\#(UUID().uuidString)","kind":"pullups","payload":"","revision":2}"#.utf8)
        let draft = try JSONDecoder().decode(StoredTrainingDraft.self, from: stored)
        #expect(draft.refused == nil && draft.isUnsent)
    }

    /// The last set of a session waits here while its activity is deleted: sent later, it would bring the session back.
    @Test func deletingAnActivity_DropsTheSetsThatWaitForIt_AndNoOthers() async throws {
        let stub = TrainingDeleteStub(now: start)
        let (activity, training) = try await activityWithTraining(stub.base)
        let instance = stub.cacheIdentity
        let kept = PullupDraft(weight: 0, sets: [3], clientRequestId: UUID(), revision: 2)
        let dropped = PullupDraft(weight: 0, sets: [4], clientRequestId: UUID(), revision: 2)
        store.save(kept, instance: instance, reader: reader, savedId: UUID())
        store.save(dropped, instance: instance, reader: reader, savedId: training)
        await ActivityViewModel(service: stub, today: CalendarDay.today(now: start)).deleteActivity(activity, drafts: store)
        #expect(store.all(instance: instance).map(\.id) == [kept.clientRequestId])
    }

    @Test func anActivityThatCouldNotBeDeleted_KeepsItsSets() async throws {
        let stub = TrainingDeleteStub(now: start, failure: .status(500))
        let (activity, training) = try await activityWithTraining(stub.base)
        let draft = PullupDraft(weight: 0, sets: [4], clientRequestId: UUID(), revision: 2)
        store.save(draft, instance: stub.cacheIdentity, reader: reader, savedId: training)
        await ActivityViewModel(service: stub, today: CalendarDay.today(now: start)).deleteActivity(activity, drafts: store)
        #expect(store.all(instance: stub.cacheIdentity).count == 1)
    }

    private func activityWithTraining(_ fixtures: FixtureActivityService) async throws -> (UUID, UUID) {
        for summary in try await fixtures.activities() {
            if let detail = try await fixtures.activity(summary.id), let id = (detail.hangboard.map(\.id) + detail.pullups.map(\.id)).first {
                return (summary.id, id)
            }
        }
        throw APIError.status(404)
    }
}
