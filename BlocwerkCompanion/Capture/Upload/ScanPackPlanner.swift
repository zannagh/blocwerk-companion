import Foundation

/// Groups small files into packs for one request each: in the order given, each pack at most `maxBytes`, files up to
/// `maxFileBytes`. Larger files, and all files when the instance takes no packs (`maxBytes` nil), go on their own.
enum ScanPackPlanner {
    /// The instance's limit for one file in a pack.
    static let maxFileBytes: Int64 = 16 * 1024 * 1024
    /// The instance's limit for files in one pack.
    static let maxFiles = 4_096

    static func packs(_ files: [ScanUploadFile], maxBytes: Int64?) -> [[ScanUploadFile]] {
        guard let maxBytes, maxBytes > 0 else {
            return []
        }
        var packs: [[ScanUploadFile]] = []
        var current: [ScanUploadFile] = []
        var size: Int64 = 0
        for file in files where file.bytes <= min(maxFileBytes, maxBytes) {
            if !current.isEmpty, size + file.bytes > maxBytes || current.count == maxFiles {
                packs.append(current)
                current = []
                size = 0
            }
            current.append(file)
            size += file.bytes
        }
        if !current.isEmpty {
            packs.append(current)
        }
        // A pack of one is no gain: that file goes on its own.
        return packs.filter { $0.count > 1 }
    }
}
