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

    /// Reads what is typed now: the matches, or the first page. The caller cancels it when something else is typed.
    func load(from service: (any GymService)?) async {
        guard let service else {
            forget()
            return
        }
        if identity != service.cacheIdentity {
            forget()
            identity = service.cacheIdentity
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

    /// The first page and the own gyms, read at the same time. The own ones also stay when the page cannot be read.
    private func loadFirstPage(from service: any GymService) async throws {
        async let page = service.gyms(page: 0)
        let mine = await readOwn(from: service)
        try Task.checkCancellation()
        own = mine ?? own
        let first = try await page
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
        isReadingMore = true
        defer { isReadingMore = false }
        do {
            let next = try await service.gyms(page: page)
            guard nextPage == page, identity == service.cacheIdentity else {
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
