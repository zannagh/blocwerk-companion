import Foundation
import RealityKit

/// Computes an exported hold scan on a Mac at several detail levels. See README.md.
@main
struct HoldModelTool {
    static func main() async {
        do {
            let options = try ToolOptions(CommandLine.arguments.dropFirst())
            try await run(options)
        } catch {
            print("Failed: \(error.localizedDescription)")
            exit(1)
        }
    }

    private static func run(_ options: ToolOptions) async throws {
        guard PhotogrammetrySession.isSupported else {
            throw ToolError(errorDescription: "This Mac cannot compute models from pictures.")
        }
        let folder = HoldScanFolder(url: try options.scanFolder())
        let record = try folder.readRecord()
        try FileManager.default.createDirectory(at: options.output, withIntermediateDirectories: true)
        print("\(record.name): \(record.way.rawValue), \(folder.pictureCount) pictures")
        var rows: [LevelResult] = []
        for level in options.levels {
            do {
                rows.append(try await compute(level, folder, record, options))
            } catch {
                print("\(level.name): failed, \(error.localizedDescription)")
            }
        }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(rows).write(to: options.output.appending(path: "results.json"))
        let table = LevelResult.table(rows)
        try table.write(to: options.output.appending(path: "results.txt"), atomically: true, encoding: .utf8)
        print("\n" + table + "\nWritten to \(options.output.path)")
        if rows.count < options.levels.count {
            exit(1)
        }
    }

    private static func compute(
        _ level: DetailLevel, _ folder: HoldScanFolder, _ record: HoldScanRecord, _ options: ToolOptions
    ) async throws -> LevelResult {
        let output = options.output
        let model = output.appending(path: "hold-\(level.name).usdz")
        let work = HoldReconstruction(
            folder: folder, record: record, detail: level.detail,
            sensitivity: options.isSensitive ? .high : .normal,
            uncut: output.appending(path: "uncut-\(level.name).usdz"), model: model)
        let (result, times) = try await work.run { step, _ in
            FileHandle.standardError.write(Data("\r\(level.name): \(step.title)          ".utf8))
        }
        let web = output.appending(path: "hold-\(level.name).glb")
        try GLBWriter.data(for: HoldModelFile.read(model), pictureSide: 1024).write(to: web)
        let webBytes = try web.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
        return LevelResult(level: level.name, result: result, times: times, webBytes: webBytes)
    }
}
