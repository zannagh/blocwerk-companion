import Foundation

/// Names a background task by its scan and file (`<scanId>/<file>`), so a task the system kept running while the app
/// was away is found again after a relaunch instead of being sent twice.
struct ScanTaskKey: Hashable, Sendable {
    var scanId: UUID
    var name: String

    var text: String {
        "\(scanId.uuidString.lowercased())/\(name)"
    }

    init(scanId: UUID, name: String) {
        self.scanId = scanId
        self.name = name
    }

    init?(_ text: String?) {
        guard let text, let slash = text.firstIndex(of: "/"),
              let scanId = UUID(uuidString: String(text[..<slash]))
        else {
            return nil
        }
        self.init(scanId: scanId, name: String(text[text.index(after: slash)...]))
    }
}
