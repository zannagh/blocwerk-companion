import Foundation

/// The instance's `/api/v1/gyms` routes. Climbs and sessions in a gym are in `ActivityPaths`.
enum GymPaths {
    static let gyms = "/api/v1/gyms"

    static func list(page: Int) -> String {
        "\(gyms)?page=\(page)&limit=50"
    }

    static func search(name: String, town: String) -> String {
        "\(gyms)/search?name=\(encoded(name))" + (town.isEmpty ? "" : "&town=\(encoded(town))")
    }

    static func gym(_ id: UUID) -> String {
        "\(gyms)/\(WallPaths.id(id))"
    }

    static func walls(_ id: UUID) -> String {
        "\(gym(id))/walls"
    }

    static func climbs(_ id: UUID) -> String {
        "\(ActivityPaths.climbs(gymId: id))?limit=20"
    }

    /// What is typed, with nothing left that means something in a query ("&", "+").
    private static func encoded(_ text: String) -> String {
        text.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? ""
    }
}
