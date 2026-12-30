import Foundation
import Testing
@testable import Blocwerk

/// "Right" on a training photo's labels.
@MainActor
struct TrainingRightTests {
    private let setup = TrainingHoldSession()

    private func open(takesRight: Bool = true) async throws -> (HoldEditorSession, TrainingLabelHolder, [UUID]) {
        setup.service.state.withLock { $0.takesRight = takesRight }
        let editing = await setup.open(nil)
        let session = try #require(editing.session)
        let holder = try #require(editing.holder)
        session.show(.unchecked)
        return (session, holder, holder.unchecked)
    }

    @Test func rightChecksTheHoldAndTheNextOneComesByItself() async throws {
        let (session, holder, ids) = try await open()
        session.model.selectedId = ids[0]
        #expect(session.asksIfRight(try #require(session.model.selected)))

        await session.answerRight(ids[0], true, at: 100)
        #expect(holder.unchecked == Array(ids.dropFirst()) && session.model.selectedId == ids[1])
        #expect(holder.stamp == 2 && !session.isSayingRight)

        // A second tap may still be meant for the hold before.
        await session.answerRight(ids[1], true, at: try #require(session.arrival?.time) + 0.1)
        #expect(holder.unchecked.count == 2)
    }

    @Test func aHoldSaidRightIsTakenBack() async throws {
        let (session, holder, ids) = try await open()
        session.model.selectedId = ids[0]
        await session.answerRight(ids[0], true, at: 100)
        session.model.selectedId = ids[0]
        #expect(session.offersTakeBack(try #require(session.model.selected)))

        await session.answerRight(ids[0], false, at: 200)
        #expect(holder.unchecked == ids && holder.saidRight.isEmpty && session.model.selectedId == ids[0])
    }

    @Test func theLastOneLetsGoAndSaysSo() async throws {
        let (session, holder, ids) = try await open()
        for (index, id) in ids.enumerated() {
            session.model.selectedId = id
            await session.answerRight(id, true, at: Double(100 * (index + 1)) + 1_000_000)
        }
        #expect(holder.unchecked.isEmpty && session.model.selectedId == nil)
        #expect(session.model.notice == TrainingText.allChecked)
    }

    @Test func onePressTooManyIsSentAgainAfterTheWait() async throws {
        let (_, holder, ids) = try await open()
        setup.service.state.withLock { $0.rateLimitsRight = 1 }
        var waits: [Int] = []
        try await holder.sayRight(ids[0], true) { waits.append($0) }
        #expect(waits == [2] && setup.service.state.withLock { $0.rightStamps } == [1, 1])
        #expect(holder.unchecked == Array(ids.dropFirst()))
    }

    @Test func labelsSavedElsewhereAreNotAnsweredOver() async throws {
        let (session, holder, ids) = try await open()
        setup.service.state.withLock { $0.labels[setup.id]?.stamp = 7 }
        session.model.selectedId = ids[0]
        await session.answerRight(ids[0], true, at: 100)
        #expect(holder.isStale && session.model.failure == TrainingText.savedMeanwhile && holder.unchecked == ids)
    }

    @Test func aTakenRightWithALostAnswerIsReadNotSentAgain() async throws {
        let (session, holder, ids) = try await open()
        setup.service.state.withLock { $0.losesRight = 1 }
        session.model.selectedId = ids[0]
        await session.answerRight(ids[0], true, at: 100)
        #expect(!holder.isStale && holder.stamp == 2 && holder.saidRight == [ids[0]])
        #expect(holder.unchecked == Array(ids.dropFirst()) && setup.service.state.withLock { $0.rightStamps } == [1])
    }

    @Test func aRightThatNeverArrivedIsSentAgain() async throws {
        let (_, holder, ids) = try await open()
        setup.service.state.withLock { $0.dropsRight = 1 }
        try await holder.sayRight(ids[0], true)
        #expect(holder.stamp == 2 && setup.service.state.withLock { $0.rightStamps } == [1, 1])
    }

    @Test func aSaveAfterALostAnswerThatCouldNotBeReadGoesThrough() async throws {
        let (session, holder, ids) = try await open()
        setup.service.state.withLock { ($0.losesRight, $0.failsDrafts) = (1, true) }
        session.model.selectedId = ids[0]
        await session.answerRight(ids[0], true, at: 100)
        #expect(holder.stamp == 1 && session.model.failure != nil)

        setup.service.state.withLock { $0.failsDrafts = false }
        session.model.change(ids[1]) { $0.paint("red") }
        await session.save()
        #expect(!holder.isStale && !session.model.hasChanges && holder.stamp == 3)
    }

    @Test func aSaveElsewhereAfterALostAnswerIsNotWrittenOver() async throws {
        let (_, holder, ids) = try await open()
        setup.service.state.withLock { ($0.dropsRight, $0.failsDrafts) = (1, true) }
        await #expect(throws: URLError.self) { try await holder.sayRight(ids[0], true) }
        setup.service.state.withLock { state in
            state.failsDrafts = false
            state.labels[setup.id]?.stamp = 9
        }
        await #expect(throws: APIError.self) { try await holder.sayRight(ids[1], true) }
        #expect(holder.isStale && setup.service.state.withLock { $0.rightStamps } == [1])
    }

    @Test func aSecondTapAfterATakeBackDoesNotSayRightAgain() async throws {
        let (session, holder, ids) = try await open()
        session.model.selectedId = ids[0]
        await session.answerRight(ids[0], true, at: 100)
        session.model.selectedId = ids[0]
        await session.answerRight(ids[0], false, at: 200)
        await session.answerRight(ids[0], true, at: try #require(session.arrival?.time) + 0.1)
        #expect(holder.unchecked == ids)
    }

    @Test func anOlderInstanceIsNotAsked() async throws {
        let (session, _, ids) = try await open(takesRight: false)
        session.model.selectedId = ids[0]
        #expect(!session.asksIfRight(try #require(session.model.selected)))
    }

    @Test func aHoldChangedHereIsCheckedBySavingIt() async throws {
        let (session, _, ids) = try await open()
        session.model.change(ids[0]) { $0.paint("red") }
        session.model.selectedId = ids[0]
        #expect(!session.asksIfRight(try #require(session.model.selected)))
    }

    @Test func theRouteAndItsBodyAreTheInstances() async throws {
        let (session, base) = StubURLProtocol.session { _ in (200, Data(#"{"stamp":4,"unchecked":[]}"#.utf8)) }
        let service = HTTPWallTrainingService(client: APIClient(baseURL: base, session: session))
        let photo = UUID(), hold = UUID()
        #expect(try await service.sayRight(photo, hold: hold, stamp: 3, right: true) == TrainingRightSaved(stamp: 4, unchecked: []))
        let request = try #require(StubURLProtocol.recorded(for: base).first)
        #expect(request.httpMethod == "PUT")
        #expect(request.url?.path() == "/api/v1/me/wall-training/projects/\(WallPaths.id(photo))/holds/\(WallPaths.id(hold))/right")
        let body = try JSONSerialization.jsonObject(with: try #require(request.httpBody)) as? [String: Any]
        #expect(body?["stamp"] as? Int == 3 && body?["right"] as? Bool == true)
    }
}
