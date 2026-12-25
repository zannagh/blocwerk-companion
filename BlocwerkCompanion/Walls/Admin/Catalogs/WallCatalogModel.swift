import Foundation
import Observation

/// One of the two lists and its changes. One call runs at a time. A change without a clear refusal is looked up in the
/// list before anything is said: it may have arrived.
@MainActor
@Observable
final class WallCatalogModel {
    let wallId: UUID
    let kind: WallCatalogKind
    /// Nil until read, and where the instance does not offer it.
    private(set) var catalog: WallCatalog?
    private(set) var failure: String?
    private(set) var isBusy = false
    /// Counts failed changes: the name fields are made anew, so a refused name does not stay in its box.
    private(set) var revision = 0

    init(wallId: UUID, kind: WallCatalogKind) {
        self.wallId = wallId
        self.kind = kind
    }

    var own: [WallCatalogEntry] {
        catalog?.entries.filter(\.own) ?? []
    }

    /// A failed read keeps what was read before.
    func load(from service: (any WallCatalogService)?) async {
        guard let service, !isBusy else {
            return
        }
        isBusy = true
        defer { isBusy = false }
        if let read = try? await service.catalog(kind, wallId: wallId) {
            catalog = read
        }
    }

    /// True when the wall has the new name now.
    func add(_ name: String, with service: (any WallCatalogService)?) async -> Bool {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else {
            return false
        }
        return await send(service) {
            try await $0.add(kind, wallId: wallId, name: name)
        } isDone: { read in
            read.entries.contains { $0.name.caseInsensitiveCompare(name) == .orderedSame }
        }
    }

    /// True when the instance has the change.
    func change(_ flag: Int, _ change: WallCatalogChange, with service: (any WallCatalogService)?) async -> Bool {
        await send(service) {
            try await $0.change(kind, wallId: wallId, flag: flag, change)
        } isDone: { read in
            read.entries.contains {
                $0.flag == flag && $0.name == (change.name ?? $0.name) && $0.hidden == (change.hidden ?? $0.hidden)
            }
        }
    }

    private func send(
        _ service: (any WallCatalogService)?, _ call: (any WallCatalogService) async throws -> WallCatalog,
        isDone: (WallCatalog) -> Bool
    ) async -> Bool {
        guard let service, !isBusy else {
            return false
        }
        isBusy = true
        failure = nil
        defer { isBusy = false }
        do {
            catalog = try await call(service)
            return true
        } catch {
            if let refusal = Self.refusal(error) {
                failure = refusal
            } else if let read = try? await service.catalog(kind, wallId: wallId) {
                catalog = read
                if isDone(read) {
                    return true
                }
                failure = kind.failure
            } else {
                failure = "No answer arrived, so this may or may not be saved."
            }
            revision += 1
            return false
        }
    }

    /// The sentence where the instance clearly did not take it; nil where nobody knows.
    private static func refusal(_ error: any Error) -> String? {
        switch error {
        case APIError.rejected(let message): message
        case APIError.rateLimited, APIError.status(429): "Too many tries. Try again later."
        case APIError.unauthorized: "Sign in again to do this."
        case APIError.status(403), APIError.status(404): "You can't do this on this wall."
        default: nil
        }
    }
}
