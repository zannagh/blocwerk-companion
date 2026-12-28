import Foundation

/// A card on the Tools page, as on the web: a heading over a list of tools,.
struct ToolSection: Identifiable {
    let title: String
    var tools: [AppTool] = []

    var id: String { title }

    /// The web's Tools page, then its Guides page.
    static let tools = [
        ToolSection(title: "Scanning", tools: [.wallScan]),
    ]

    static let guides = [
        ToolSection(title: "Homewalls", tools: [.volumeCalculator, .angleWedge]),
    ]
}
