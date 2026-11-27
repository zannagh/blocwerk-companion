import Foundation

enum FreeSpace {
    /// Bytes the system would give the app for files the user asked for. Nil when unknown.
    static func available(at url: URL = .documentsDirectory) -> Int64? {
        // A fresh URL each time: resource values are cached on the instance.
        let fresh = URL(filePath: url.path)
        let values = try? fresh.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey])
        return values?.volumeAvailableCapacityForImportantUsage
    }
}
