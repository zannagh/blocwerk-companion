import Foundation

/// The reader's own marks on a wall's boulders: ticks, favourites and projects. Empty without a mine document.
struct MineMarks: Hashable, Sendable {
    private let ticks: [UUID: MineDocumentTick]
    private let favourites: Set<UUID>
    private let projects: Set<UUID>
    /// The reader's own ratings, by boulder; nil when the instance does not send them (an older server).
    private var ratings: [UUID: Int]?

    static let none = MineMarks(ticks: [], favourites: [], projects: [])

    init(ticks: [MineDocumentTick], favourites: [UUID], projects: [UUID]) {
        // The last tick of a boulder wins, as on the server.
        self.ticks = Dictionary(ticks.map { ($0.boulderId, $0) }, uniquingKeysWith: { _, last in last })
        self.favourites = Set(favourites)
        self.projects = Set(projects)
    }

    private init(ticks: [UUID: MineDocumentTick], favourites: Set<UUID>, projects: Set<UUID>) {
        self.ticks = ticks
        self.favourites = favourites
        self.projects = projects
    }

    /// The marks with the writes still in the queue applied, so the page shows them at once.
    func applying(_ pending: [QueuedMark]) -> MineMarks {
        var ticks = ticks
        var favourites = favourites
        var projects = projects
        for mark in pending {
            let id = mark.boulderId
            switch mark.action {
            case .logAttempt(let type, _, let at, _, _):
                let old = ticks[id]
                ticks[id] = MineDocumentTick(
                    boulderId: id, attempts: (old?.attempts ?? 0) + 1, sent: old?.sent == true || type == .send,
                    flashed: old?.flashed == true || type == .flash, lastAt: at)
            case .setFavorite(let on):
                if on { favourites.insert(id) } else { favourites.remove(id) }
            case .setProject(let on):
                if on { projects.insert(id) } else { projects.remove(id) }
            case .setRating, .addComment, .deleteAttempt, .deleteComment, .createBoulder, .reviseBoulder, .logGrade:
                break
            }
        }
        var marks = MineMarks(ticks: ticks, favourites: favourites, projects: projects)
        marks.ratings = ratings
        return marks
    }

    init(document: MineDocument) {
        self.init(ticks: document.ticks, favourites: document.favourites, projects: document.projects ?? [])
        ratings = document.ratings.map { list in
            Dictionary(list.map { ($0.boulderId, $0.stars) }, uniquingKeysWith: { _, last in last })
        }
    }

    /// Whether the instance sent the reader's ratings at all.
    var knowsRatings: Bool {
        ratings != nil
    }

    func rating(for boulderId: UUID) -> Int? {
        ratings?[boulderId]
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
