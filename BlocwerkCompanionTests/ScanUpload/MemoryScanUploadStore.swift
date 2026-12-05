import Foundation
import Synchronization
@testable import Blocwerk

final class MemoryScanUploadStore: ScanUploadStore {
    private let records = Mutex<[ScanUploadRecord]>([])

    func load() -> [ScanUploadRecord] {
        records.withLock { $0 }
    }

    func save(_ records: [ScanUploadRecord]) {
        self.records.withLock { $0 = records }
    }
}
