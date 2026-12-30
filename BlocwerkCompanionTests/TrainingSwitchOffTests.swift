import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// The question before a wall's switch goes off.
@MainActor
struct TrainingSwitchOffTests {
    /// A wall that is on; its second read is held until released.
    private final class HeldWall: TrainingWallService {
        let gate = AsyncGate()
        private let reads = Mutex(0)

        func wall(_ wallId: UUID) async throws -> TrainingWall {
            let read = reads.withLock { count in
                count += 1
                return count
            }
            if read == 2 {
                await gate.wait()
            }
            return TrainingWall(
                on: true, since: nil, textChanged: false, canSwitchOn: true, photos: 1,
                text: TrainingWallText(version: 1, paragraphs: []))
        }

        func switchOn(_ wallId: UUID, textVersion: Int) async throws -> TrainingWall { throw APIError.status(500) }
        func switchOff(_ wallId: UUID) async throws {}
        func offer(_ wallId: UUID) async throws -> TrainingWallOffer { throw APIError.status(500) }
        func makePhotos(_ wallId: UUID, generation: Int) async throws -> TrainingWallMade { throw APIError.status(500) }
        func readNotice(version: Int) async throws {}
    }

    @Test(.timeLimit(.minutes(1))) func theQuestionComesOnlyWhenAYesCanBeTaken() async {
        let service = HeldWall()
        let model = TrainingWallModel(wallId: UUID())
        let asking = Task { await model.askToSwitchOff(service) }
        await service.gate.requested()
        #expect(model.isBusy && model.switchOffQuestion == nil)
        service.gate.release()
        await asking.value
        #expect(!model.isBusy && model.switchOffQuestion?.photos == 1)
    }
}
