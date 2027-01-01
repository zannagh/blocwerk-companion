@testable import Blocwerk
import Foundation
import Testing

/// A made-up finished scan on disk, with files of known sizes.
struct HoldScanPicturesSupport {
    let store = HoldScanStore(
        root: .temporaryDirectory.appending(path: "HoldScanPicturesTests-\(UUID().uuidString)"))

    static let result = HoldScanResult(pictures: 12, size: [0.1, 0.1, 0.1], triangles: 1, modelBytes: 1)

    func remove() {
        try? FileManager.default.removeItem(at: store.root)
    }

    /// Model 3000 bytes, second shape 2000, uncut 4000, checkpoint 5000, twelve pictures of 1000 with 500 of depth.
    func scan(computed: Bool = true) throws -> HoldScanItem {
        let item = try store.create(way: .wallGuide, device: "iPhone18,1", system: "26.1")
        let folder = item.folder
        for number in 1...HoldReconstruction.fewestPictures {
            try write(1000, to: folder.pictures.appending(path: "\(number).heic"))
            try write(500, to: folder.pictures.appending(path: "\(number).depth"))
        }
        try FileManager.default.createDirectory(at: folder.checkpoint, withIntermediateDirectories: true)
        try write(5000, to: folder.checkpoint.appending(path: "state"))
        try write(4000, to: folder.uncut)
        if computed {
            try write(3000, to: folder.model)
            try write(2000, to: folder.wholeModel)
            var record = item.record
            record.state = .computed
            record.result = Self.result
            record.result?.other = HoldModelNumbers(size: [0.2, 0.1, 0.1], triangles: 2, modelBytes: 2000)
            try folder.write(record)
        }
        return try #require(store.items().first { $0.id == item.id })
    }

    private func write(_ bytes: Int, to file: URL) throws {
        try Data(repeating: 1, count: bytes).write(to: file)
    }
}
