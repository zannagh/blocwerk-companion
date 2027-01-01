import Foundation

/// The times and numbers of a scan as plain text, for reading without the app.
enum HoldTimesText {
    static func text(for record: HoldScanRecord) -> String {
        var lines = [record.name, "Way: \(record.way.rawValue)", "Device: \(record.device), iOS \(record.system)", ""]
        lines += record.times.map { "\($0.step.title): \(seconds($0.seconds))" }
        lines.append("Together: \(seconds(record.times.total))")
        if let result = record.result {
            lines.append("")
            lines += numbers(of: result).map { "\($0.title): \($0.value)" }
        }
        let memory = memory(of: record)
        if !memory.isEmpty {
            lines.append("")
            lines += memory.map { "\($0.title): \($0.value)" }
        }
        if case .failed(let reason) = record.state {
            lines += ["", "Failed: \(reason)"]
        }
        return lines.joined(separator: "\n") + "\n"
    }

    static func numbers(of result: HoldScanResult) -> [(title: String, value: String)] {
        let placed = result.placedPictures.map { "\($0) of \(result.pictures)" } ?? "\(result.pictures)"
        var numbers = [
            ("Pictures used", placed),
            ("Size", size(of: result)),
            ("Triangles", result.triangles.formatted()),
            ("File size", result.modelBytes.formatted(.byteCount(style: .file))),
        ]
        if let taken = result.takenPictures {
            numbers.insert(("Pictures in the scan", "\(taken)"), at: 1)
        }
        if let error = result.poseError {
            numbers.append(("Camera places fit to", millimetres(error)))
        }
        if let height = result.cutHeight {
            numbers.append(("Cut above the wall", millimetres(height)))
        }
        if let offset = result.wallOffset {
            numbers.append(("Depth sensor off by", millimetres(abs(offset))))
        }
        if let isFree = result.isFree {
            let clipped = HoldCutText.missingBack(of: result).map { "Yes, but its back \($0) mm are missing" }
            let isShownFree = isFree && result.keepsPart != true
            numbers.append(("Free of wall and neighbours", isShownFree ? clipped ?? "Yes" : "No"))
        }
        if result.isSplit == true {
            numbers.append(("Part along a crease", result.keepsPart == true ? "Put back" : "Cut off"))
        }
        return numbers.map { (title: $0.0, value: $0.1) }
    }

    static func memory(of record: HoldScanRecord) -> [(title: String, value: String)] {
        [("Memory iOS gives the app", record.memory?.allowed), ("Most memory used", record.memory?.peak)]
            .compactMap { title, bytes in
                bytes.map { (title: title, value: $0.formatted(.byteCount(style: .file))) }
            }
    }

    static func size(of result: HoldScanResult) -> String {
        [result.size.x, result.size.y, result.size.z]
            .map { ($0 * 100).formatted(.number.precision(.fractionLength(1))) }.joined(separator: " x ") + " cm"
    }

    static func seconds(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0))) + " s"
    }

    private static func millimetres(_ metres: Float) -> String {
        (metres * 1000).formatted(.number.precision(.fractionLength(1))) + " mm"
    }
}
