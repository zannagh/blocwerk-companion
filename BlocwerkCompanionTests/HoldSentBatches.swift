import Synchronization
@testable import Blocwerk

/// What a test's panel was asked for: its reads, and the batches it was to save.
final class HoldSentBatches: Sendable {
    let reads = Mutex(0)
    let sent = Mutex<[PanelHoldBatch]>([])
}
