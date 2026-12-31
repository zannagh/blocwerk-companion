import Foundation

/// Where an entry's page is: in the app where it has one, else on the website.
enum AttentionDestination: Equatable {
    /// Pages of the Walls tab, from its list on.
    case app([WallRoute])
    case web(String)

    /// The website's own page of everything that waits, where the answers the app cannot give are.
    static let websitePage = "/attention"

    static func of(_ entry: AttentionEntry) -> AttentionDestination? {
        switch entry.known {
        case .accessRequest:
            entry.wallId.map { .app([.wall($0), .wallSettings($0)]) } ?? web(entry)
        case .wallUpdate:
            entry.wallId.map { .app([.wall($0), .wallUpdate($0)]) } ?? web(entry)
        case .disputedGrade:
            boulder(entry)
        case .report:
            reports(entry)
        case .newGym:
            .app([.gym(entry.entryId)])
        default:
            web(entry)
        }
    }

    private static func web(_ entry: AttentionEntry) -> AttentionDestination? {
        entry.path.map { .web($0) }
    }

    /// A gym section's boulder has the gym named; a wall's has not.
    private static func boulder(_ entry: AttentionEntry) -> AttentionDestination? {
        guard let wall = entry.wallId else {
            return web(entry)
        }
        if let gym = entry.gymId {
            return .app([
                .gym(gym), .gymSection(gymId: gym, sectionId: wall),
                .sectionBoulder(gymId: gym, sectionId: wall, boulderId: entry.entryId),
            ])
        }
        return .app([.wall(wall), .boulder(wallId: wall, boulderId: entry.entryId)])
    }

    /// The server's path says whose queue it is; the administrator's own queue is only on the website.
    private static func reports(_ entry: AttentionEntry) -> AttentionDestination? {
        guard let path = entry.path else {
            return nil
        }
        let parts = path.prefix { $0 != "?" }.split(separator: "/").map(String.init)
        if parts.count == 3, parts[0] == "gyms", parts[2] == "reports", let gym = UUID(uuidString: parts[1]) {
            return .app([.gym(gym), .gymReports(gym)])
        }
        if parts.first == "walls", let wall = entry.wallId {
            return .app([.wall(wall), .wallReports(wall)])
        }
        return .web(path)
    }
}
