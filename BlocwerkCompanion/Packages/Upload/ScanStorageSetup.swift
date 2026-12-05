import Foundation
import os

/// At every launch: keeps the scans out of the iCloud backup (several GB each; they live on the instance once
/// uploaded), and repairs a change of panel photos the app did not finish. A failure is logged and tried again at the
/// next launch.
enum ScanStorageSetup {
    private static let log = Logger(subsystem: Bundle.main.bundleIdentifier ?? "blocwerk", category: "scan-storage")

    /// Off the main actor: listing the scans walks their folders.
    @concurrent
    static func run(store: PackageStore = PackageStore()) async {
        do {
            try store.excludeFromBackup()
        } catch {
            log.error("Scans could not be excluded from the backup: \(error.localizedDescription, privacy: .public)")
        }
        store.repairPhotos()
    }
}
