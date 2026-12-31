import Foundation

/// A card on the Tools page, as on the web: a heading over its tools.
struct ToolSection: Identifiable {
    let title: String
    var tools: [AppTool] = []

    var id: String { title }

    /// The web's Tools page.
    /// - Parameter scansHolds: whether someone is signed in and this iPhone can scan a hold.
    static func tools(scansHolds: Bool) -> [ToolSection] {
        [ToolSection(title: "Scanning", tools: scansHolds ? [.wallScan, .holdScan] : [.wallScan])]
    }

    /// The web's Guides page.
    static let guides = [
        ToolSection(title: "Homewalls", tools: [.volumeCalculator, .angleWedge]),
    ]
}
