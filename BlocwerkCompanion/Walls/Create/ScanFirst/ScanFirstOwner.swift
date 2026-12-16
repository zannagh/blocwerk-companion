import Foundation

/// Who a waiting scan-first wall belongs to on this device: the instance it was made on and the account signed in there.
/// Another instance, or another account on the same instance, never sees or continues it.
struct ScanFirstOwner: Codable, Hashable, Sendable {
    let instance: URL
    let account: UUID
}

extension ScanFirstOwner {
    /// Nil while the instance or the signed-in account is not known.
    init?(instance: URL?, account: UUID?) {
        guard let instance, let account else {
            return nil
        }
        self.init(instance: instance, account: account)
    }
}
