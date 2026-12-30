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

    /// The reader's requests to maintain a gym.
    static let claims = "\(gyms)/claims"

    static func claims(of gymId: UUID) -> String {
        "\(gym(gymId))/claims"
    }

    static func gym(_ id: UUID) -> String {
        "\(gyms)/\(WallPaths.id(id))"
    }

    static func walls(_ id: UUID) -> String {
        "\(gym(id))/walls"
    }

    static func sections(_ id: UUID) -> String {
        "\(gym(id))/sections"
    }

    static func section(_ id: UUID, in gymId: UUID) -> String {
        "\(sections(gymId))/\(WallPaths.id(id))"
    }

    static func boulders(of sectionId: UUID, in gymId: UUID, archived: Bool) -> String {
        "\(sections(gymId))/\(WallPaths.id(sectionId))/boulders" + (archived ? "?archived=true" : "")
    }

    static func similar(grade: String?, levelId: UUID?, holdColor: String, in sectionId: UUID, of gymId: UUID) -> String {
        let how = [grade.map { "grade=\(encoded($0))" }, levelId.map { "levelId=\(WallPaths.id($0))" }]
            .compactMap(\.self).joined(separator: "&")
        return "\(boulders(of: sectionId, in: gymId, archived: false))/similar?\(how)&holdColor=\(encoded(holdColor))"
    }

    static func gradeDisputes(of sectionId: UUID, in gymId: UUID) -> String {
        "\(sections(gymId))/\(WallPaths.id(sectionId))/grade-disputes"
    }

    static func boulder(_ id: UUID, in gymId: UUID) -> String {
        "\(gym(gymId))/boulders/\(WallPaths.id(id))"
    }

    static func comments(on boulderId: UUID, in gymId: UUID) -> String {
        "\(boulder(boulderId, in: gymId))/comments?limit=500"
    }

    static func climbs(_ id: UUID) -> String {
        "\(ActivityPaths.climbs(gymId: id))?limit=20"
    }

    /// What is typed, with nothing left that means something in a query ("&", "+").
    private static func encoded(_ text: String) -> String {
        text.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? ""
    }
}
