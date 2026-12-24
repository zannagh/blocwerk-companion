import Foundation
import Observation

/// The gyms of the instance, by name, or those that match what is typed.
@MainActor
@Observable
final class GymListModel {
    var name = ""
    var town = ""
    private(set) var gyms: [Gym]?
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
                let first = try await service.gyms(page: 0)
                try Task.checkCancellation()
                (gyms, nextPage) = (first?.gyms, first?.nextPage)
                isOffered = first != nil
                defaults.set(isOffered, forKey: Self.key(service))
            }
            error = nil
        } catch {
            if !Task.isCancelled {
                self.error = ActivityError.message(for: error, doing: "load the gyms")
            }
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
    }

    private static func key(_ service: any GymService) -> String {
        "gymsOffered.\(service.cacheIdentity)"
    }
}
