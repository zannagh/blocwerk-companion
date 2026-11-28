import Foundation

/// The reader's own marks on a wall's boulders: ticks, favourites and projects. Empty without a mine document.
struct MineMarks: Hashable, Sendable {
    private let ticks: [UUID: MineDocumentTick]
    private let favourites: Set<UUID>
    private let projects: Set<UUID>

    static let none = MineMarks(ticks: [], favourites: [], projects: [])

    init(ticks: [MineDocumentTick], favourites: [UUID], projects: [UUID]) {
        // The last tick of a boulder wins, as on the server.
        self.ticks = Dictionary(ticks.map { ($0.boulderId, $0) }, uniquingKeysWith: { _, last in last })
        self.favourites = Set(favourites)
        self.projects = Set(projects)
    }

    init(document: MineDocument) {
        self.init(ticks: document.ticks, favourites: document.favourites, projects: document.projects ?? [])
    }

    var isEmpty: Bool {
        ticks.isEmpty && favourites.isEmpty && projects.isEmpty
    }

    func tick(for boulderId: UUID) -> MineDocumentTick? {
        ticks[boulderId]
    }

    func isSent(_ boulderId: UUID) -> Bool {
        guard let tick = ticks[boulderId] else {
            return false
        }
        return tick.sent || tick.flashed
    }

    func isFlashed(_ boulderId: UUID) -> Bool {
        ticks[boulderId]?.flashed == true
    }

    func isFavourite(_ boulderId: UUID) -> Bool {
        favourites.contains(boulderId)
    }

    func isProject(_ boulderId: UUID) -> Bool {
        projects.contains(boulderId)
    }
}
