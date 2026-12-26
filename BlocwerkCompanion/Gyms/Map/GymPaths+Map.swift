import Foundation

extension GymPaths {
    static func map(_ id: UUID) -> String {
        "\(gym(id))/map"
    }
}
