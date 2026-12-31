import Foundation

/// `hold-model <export.zip or folder> [--levels reduced,medium,full] [--out <folder>] [--sensitivity normal|high]`
struct ToolOptions {
    static let usage = "Usage: hold-model <export.zip or folder> [--levels preview,reduced,medium,full,raw] [--out <folder>]"
        + " [--sensitivity normal|high]"

    let input: URL
    var levels: [DetailLevel] = [.reduced, .medium, .full]
    var output: URL
    var isSensitive = false

    init(_ arguments: ArraySlice<String>) throws {
        var rest = Array(arguments)
        guard let first = rest.first, !first.hasPrefix("-") else {
            throw ToolError(errorDescription: Self.usage)
        }
        rest.removeFirst()
        input = URL(filePath: first)
        output = input.deletingPathExtension().appendingPathExtension("models")
        while rest.count >= 2 {
            let value = rest[1]
            switch rest[0] {
            case "--levels":
                levels = try value.split(separator: ",").map { name in
                    guard let level = DetailLevel(rawValue: String(name)) else {
                        throw ToolError(errorDescription: "There is no level \"\(name)\".\n" + Self.usage)
                    }
                    return level
                }
            case "--out":
                output = URL(filePath: value, directoryHint: .isDirectory)
            case "--sensitivity" where ["normal", "high"].contains(value):
                isSensitive = value == "high"
            default:
                throw ToolError(errorDescription: Self.usage)
            }
            rest.removeFirst(2)
        }
        guard rest.isEmpty else {
            throw ToolError(errorDescription: Self.usage)
        }
    }

    /// The scan itself. An export is unpacked beside the results.
    func scanFolder() throws -> URL {
        guard input.pathExtension.lowercased() == "zip" else {
            return input
        }
        let unpacked = output.appending(path: "scan", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: unpacked, withIntermediateDirectories: true)
        let process = Process()
        process.executableURL = URL(filePath: "/usr/bin/ditto")
        process.arguments = ["-x", "-k", input.path, unpacked.path]
        try process.run()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else {
            throw ToolError(errorDescription: "The export could not be unpacked.")
        }
        return unpacked
    }
}
