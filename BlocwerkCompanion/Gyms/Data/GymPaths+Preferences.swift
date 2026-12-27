import Foundation

extension GymPaths {
    static func favourite(_ id: UUID) -> String {
        "\(gym(id))/favourite"
    }

    static func mapFilter(_ id: UUID) -> String {
        "\(gym(id))/map-filter"
    }
}
