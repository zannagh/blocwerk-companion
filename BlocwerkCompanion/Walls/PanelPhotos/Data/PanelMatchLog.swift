import Foundation
import os

/// What came of comparing a photo with the old ones: numbers and errors only, no names and no pictures.
enum PanelMatchLog {
    private static let log = Logger(subsystem: Bundle.main.bundleIdentifier ?? "blocwerk", category: "panel-match")

    static func failed(_ error: any Error) {
        log.error("Photos not compared: \(String(describing: error), privacy: .public)")
    }

    static func compared(_ distances: [PanelCell: Double]) {
        let values = distances.sorted { $0.key < $1.key }.map { "(\($0.key.col),\($0.key.row)) \($0.value)" }
        log.info("Distances: \(values.joined(separator: ", "), privacy: .public)")
    }
}
