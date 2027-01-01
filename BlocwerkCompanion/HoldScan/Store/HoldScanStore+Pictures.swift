import Foundation

/// What only serves another computation of a scan: its size, and its removal.
extension HoldScanStore {
    func removePictures(of folder: HoldScanFolder) throws {
        for url in folder.onlyForComputing where FileManager.default.fileExists(atPath: url.path) {
            try FileManager.default.removeItem(at: url)
        }
    }

    static func pictureBytes(of folder: HoldScanFolder) -> Int64 {
        folder.onlyForComputing.reduce(0) { total, url in
            let file = try? url.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey])
            return total + (file?.isRegularFile == true ? Int64(file?.fileSize ?? 0) : bytes(in: url))
        }
    }
}
