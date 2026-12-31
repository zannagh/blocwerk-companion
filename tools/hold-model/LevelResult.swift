import Foundation

/// What one detail level gave.
struct LevelResult: Codable {
    let level: String
    let result: HoldScanResult
    let times: [HoldStepTime]
    /// Size of the glTF for the website.
    let webBytes: Int

    static func table(_ rows: [LevelResult]) -> String {
        rows.map { row in
            var lines = [row.level]
            lines += row.times.map { "  \($0.step.title): \(HoldTimesText.seconds($0.seconds))" }
            lines += HoldTimesText.numbers(of: row.result).map { "  \($0.title): \($0.value)" }
            lines.append("  glTF for the website: \(row.webBytes.formatted(.byteCount(style: .file)))")
            return lines.joined(separator: "\n")
        }
        .joined(separator: "\n") + "\n"
    }
}
