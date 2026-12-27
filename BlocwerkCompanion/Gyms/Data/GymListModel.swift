import Foundation
import Observation

/// The gyms of the instance, by name, or those that match what is typed. While nothing is searched, the reader's own
/// stand apart.
@MainActor
@Observable
final class GymListModel {
    var name = ""
    var town = ""
    private(set) var gyms: [Gym]?
    /// The gyms whose team the reader is on, hidden ones too: no list and no search has a hidden gym.
    private(set) var own: [Gym] = []
    private(set) var nextPage: Int?
    private(set) var error: String?
    private(set) var isReadingMore = false
    /// Whether the instance has gyms. Remembered, so the switch to them does not come late with every start.
    private(set) var isOffered = false

    /// The instance and the account what is shown was read for.
    @ObservationIgnored private var identity: String?
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    /// The instance takes a name of two characters or more; the town only narrows it.
    var isSearching: Bool {
        typedName.count >= 2
    }

    var hasTownAlone: Bool {
        !isSearching && !typedTown.isEmpty
    }

    /// The own gyms that stand above the list: none while searching.
    var ownShown: [Gym] {
        isSearching ? [] : own
    }

    /// The list without what stands above it; every match while searching. Nil until it was read.
    var listed: [Gym]? {
        let above = Set(ownShown.map(\.id))
        return gyms?.filter { !above.contains($0.id) }
    }

    /// What the instance said when a star was refused.
    private(set) var starError: String?
    @ObservationIgnored private var starring: Set<UUID> = []

    /// The listed gyms the reader stars, the home gym first, the others by name.
    func favourites(home: UUID?) -> [Gym] {
        GymOrder.favourites(in: listed ?? [], home: home)
    }

    /// The listed gyms that are not starred.
    func others(home: UUID?) -> [Gym] {
        GymOrder.others(in: listed ?? [], home: home)
    }

    /// Stars the gym, or takes the star back, at once; put back when the instance does not take it. An instance without
    /// stars is noted, and shows none from then on.
    func toggleStar(_ gym: Gym, from service: any GymService) async {
        guard starring.insert(gym.id).inserted else {
            return
        }
        defer { starring.remove(gym.id) }
        let favourite = !gym.isStarred
        starError = nil
        mark(gym.id, favourite)
        switch await service.star(gym.id, favourite) {
        case .done:
            break
        case .unsupported:
            mark(gym.id, !favourite)
        case .failed(let words):
            mark(gym.id, !favourite)
            starError = words
        }
    }

    private func mark(_ id: UUID, _ favourite: Bool) {
        for index in (gyms ?? []).indices where gyms?[index].id == id {
            gyms?[index].isFavourite = favourite
        }
        for index in own.indices where own[index].id == id {
            own[index].isFavourite = favourite
        }
    }

    /// Reads what is typed now: the matches, or the first page. The caller cancels it when something else is typed.
    /// Another `owner` (account) starts anew: the own gyms, hidden ones by name, are nobody else's to see.
    func load(from service: (any GymService)?, owner: String? = nil) async {
        guard let service else {
            forget()
            return
        }
        let reader = "\(service.cacheIdentity) \(owner ?? "")"
        if identity != reader {
            forget()
            identity = reader
            isOffered = Self.isRemembered(service, in: defaults)
        }
        do {
            if isSearching {
                // One read once the typing rests, not one for each letter.
                try await Task.sleep(for: .milliseconds(300))
                let found = try await service.search(name: typedName, town: typedTown)
                try Task.checkCancellation()
                (gyms, nextPage) = (found, nil)
            } else {
                try await loadFirstPage(from: service)
            }
            error = nil
        } catch {
            if !Task.isCancelled {
                self.error = ActivityError.message(for: error, doing: "load the gyms")
            }
        }
    }

    /// The first page and the own gyms, read at the same time. Slow own ones do not hold the page back, and they also
    /// come when the page cannot be read.
    private func loadFirstPage(from service: any GymService) async throws {
        async let mine = readOwn(from: service)
        var failure: (any Error)?
        do {
            try await showFirstPage(from: service)
        } catch {
            failure = error
        }
        let found = await mine
        try Task.checkCancellation()
        own = found ?? own
        if let failure {
            throw failure
        }
    }

    private func showFirstPage(from service: any GymService) async throws {
        let first = try await service.gyms(page: 0)
        try Task.checkCancellation()
        (gyms, nextPage) = (first?.gyms, first?.nextPage)
        isOffered = first != nil
        defaults.set(isOffered, forKey: Self.key(service))
    }

    /// None from an instance without the route. Nil when the read failed, which says nothing: the list does not need it.
    private func readOwn(from service: any GymService) async -> [Gym]? {
        do {
            return try await service.mine() ?? []
        } catch {
            return nil
        }
    }

    /// Whether the instance's list of gyms was answered before.
    static func isRemembered(_ service: any GymService, in defaults: UserDefaults) -> Bool {
        defaults.bool(forKey: key(service))
    }

    /// Adds the next page, unless something was typed meanwhile.
    func more(from service: (any GymService)?) async {
        guard let service, let page = nextPage, !isReadingMore else {
            return
        }
        let reader = identity
        isReadingMore = true
        defer { isReadingMore = false }
        do {
            let next = try await service.gyms(page: page)
            guard nextPage == page, identity == reader else {
                return
            }
            let known = Set((gyms ?? []).map(\.id))
            gyms = (gyms ?? []) + (next?.gyms ?? []).filter { !known.contains($0.id) }
            nextPage = next?.nextPage
            error = nil
        } catch {
            self.error = ActivityError.message(for: error, doing: "load more gyms")
        }
    }

    private var typedName: String { name.trimmingCharacters(in: .whitespaces) }
    private var typedTown: String { town.trimmingCharacters(in: .whitespaces) }

    private func forget() {
        (identity, gyms, nextPage, error, isOffered) = (nil, nil, nil, nil, false)
        own = []
    }

    private static func key(_ service: any GymService) -> String {
        "gymsOffered.\(service.cacheIdentity)"
    }
}
