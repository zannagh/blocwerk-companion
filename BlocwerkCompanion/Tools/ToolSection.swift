import Foundation

/// A card on the Tools page, as on the web: a heading over a list of tools, or "coming soon".
struct ToolSection: Identifiable {
    let title: String
    var tools: [AppTool] = []

    var id: String { title }

    /// The web's Tools page, then its Guides page.
    static let tools = [
        ToolSection(title: "Wall scan", tools: [.wallScan]),
        ToolSection(title: "Image Stitcher", tools: [.imageStitcher]),
    ]

    static let guides = [
        ToolSection(title: "Homewalls", tools: [.volumeCalculator, .angleWedge]),
        ToolSection(title: "Training"),
        ToolSection(title: "Shoes"),
        ToolSection(title: "Equipment"),
    ]
}
