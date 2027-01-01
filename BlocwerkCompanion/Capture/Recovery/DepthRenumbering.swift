import Foundation

/// Names the depth maps after their frames' places in the manifest again. `depth/f000012.png` belongs to frame 12 of
/// the whole list, so once frames are left out, every map after them needs another name.
///
/// Safe at every step: a renamed map gets a name that was never used (`depth/r1-f000011.png`) as a second link to the
/// same file, and the old names stay until the manifest with the new ones is written.
struct DepthRenumbering: Sendable {
    /// The maps of the frames that are still listed, in the frames' order.
    private(set) var entries: [DepthEntry] = []
    /// The new name of each renamed file, depth and confidence, by its old one.
    private(set) var renamed: [String: String] = [:]

    init(_ depth: [DepthEntry], frames: [FrameEntry]) {
        let places = Dictionary(
            frames.enumerated().map { ($0.element.t, $0.offset) }, uniquingKeysWith: { first, _ in first })
        let round = 1 + (depth.compactMap { Self.round($0.file) }.max() ?? 0)
        for var entry in depth {
            guard let place = places[entry.t], frames[place].segment == entry.segment else {
                continue
            }
            if Self.frameIndex(entry.file) != place || Self.frameIndex(entry.confidenceFile) != place {
                let name = "r\(round)-f" + String(format: "%06d", place) + ".png"
                renamed[entry.file] = "depth/\(name)"
                renamed[entry.confidenceFile] = "confidence/\(name)"
                entry.file = "depth/\(name)"
                entry.confidenceFile = "confidence/\(name)"
            }
            entries.append(entry)
        }
        entries.sort { $0.t < $1.t }
    }

    /// Before the manifest is written. Links an interrupted pass left are made anew.
    func link(in package: PackageWriter) throws {
        for (old, new) in renamed {
            try? FileManager.default.removeItem(at: package.url(new))
            try FileManager.default.linkItem(at: package.url(old), to: package.url(new))
        }
    }

    /// After the manifest is written.
    func removeOldNames(in package: PackageWriter) {
        for old in renamed.keys {
            try? FileManager.default.removeItem(at: package.url(old))
        }
    }

    /// 12 of `depth/f000012.png` and of `depth/r1-f000012.png`, as the server's reader takes it.
    static func frameIndex(_ file: String) -> Int? {
        file.firstMatch(of: /f(\d+)\.png$/).flatMap { Int($0.1) }
    }

    private static func round(_ file: String) -> Int? {
        file.firstMatch(of: /\/r(\d+)-f/).flatMap { Int($0.1) }
    }
}
