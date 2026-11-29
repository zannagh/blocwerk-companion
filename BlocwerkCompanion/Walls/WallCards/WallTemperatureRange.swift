import Foundation

/// The web chart's windows.
enum WallTemperatureRange: String, CaseIterable, Identifiable {
    case day = "24h"
    case week = "7d"
    case month = "30d"
    case year = "1y"
    case all

    var id: String { rawValue }

    var label: String {
        self == .all ? "All" : rawValue
    }
}
