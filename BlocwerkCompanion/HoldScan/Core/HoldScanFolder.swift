import Foundation

/// The files of one scan. The Mac tool reads the same folder from an export.
struct HoldScanFolder: Equatable, Hashable, Sendable {
    static let recordFile = "scan.json"

    let url: URL

    var record: URL { url.appending(path: Self.recordFile) }
    var times: URL { url.appending(path: "times.txt") }
    var pictures: URL { url.appending(path: "pictures", directoryHint: .isDirectory) }
    var model: URL { url.appending(path: "hold.usdz") }
    /// Of a split hold the model with what was cut off still on it; `model` is the one without.
    var wholeModel: URL { url.appending(path: "whole.usdz") }
    /// The model before the cut: the hold with the wall round it.
    var uncut: URL { url.appending(path: "uncut.usdz") }
    /// Apple's saved progress. Only of use on this iPhone, so an export leaves it out.
    var checkpoint: URL { url.appending(path: "checkpoint", directoryHint: .isDirectory) }

    /// What only serves another computation of the model; a finished scan can do without.
    var onlyForComputing: [URL] { [pictures, checkpoint, uncut] }

    func readRecord() throws -> HoldScanRecord {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(HoldScanRecord.self, from: Data(contentsOf: record))
    }

    func write(_ value: HoldScanRecord) throws {
        try Self.encoder.encode(value).write(to: record, options: .atomic)
        try HoldTimesText.text(for: value).write(to: times, atomically: true, encoding: .utf8)
    }

    /// The details of all pictures of the app's own guide whose files are complete, in order.
    func readPictures() -> [HoldPicture] {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return files(withExtension: "json")
            .compactMap { try? decoder.decode(HoldPicture.self, from: Data(contentsOf: $0)) }
            .filter { FileManager.default.fileExists(atPath: pictures.appending(path: $0.imageFile).path) }
            .sorted { $0.number < $1.number }
    }

    /// The details go last: a picture counts once they are there.
    func write(_ picture: HoldPicture, image: Data, depth: Data?) throws {
        try image.write(to: pictures.appending(path: picture.imageFile), options: .atomic)
        try depth?.write(to: pictures.appending(path: picture.depthFile), options: .atomic)
        try Self.encoder.encode(picture).write(to: pictures.appending(path: picture.detailsFile), options: .atomic)
    }

    var pictureCount: Int { imageFiles.count }

    var imageFiles: [URL] { files(withExtension: "heic") }

    private func files(withExtension type: String) -> [URL] {
        let all = try? FileManager.default.contentsOfDirectory(at: pictures, includingPropertiesForKeys: nil)
        return (all ?? []).filter { $0.pathExtension.lowercased() == type }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
    }

    private static var encoder: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }
}
