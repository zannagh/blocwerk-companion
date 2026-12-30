import Foundation

extension GymPaths {
    static func favourite(_ id: UUID) -> String {
        "\(gym(id))/favourite"
    }

    static func mapFilter(_ id: UUID, levels: Bool = true) -> String {
        // Levels are answered, and can be cleared, only where they are asked for; an older instance ignores it.
        "\(gym(id))/map-filter\(levels ? "?levels=true" : "")"
    }
}
