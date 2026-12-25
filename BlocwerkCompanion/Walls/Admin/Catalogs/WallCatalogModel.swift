import Foundation
import Observation

/// One of the two lists and its changes. One call runs at a time; only a name waits for it. A change without a clear refusal is looked up in the
/// list before anything is said: it may have arrived.
@MainActor
@Observable
final class WallCatalogModel {
    let wallId: UUID
    let kind: WallCatalogKind
    /// Nil until read, and where the instance does not offer it.
    private(set) var catalog: WallCatalog?
    private(set) var failure: String?
    /// Whose change failed; nil for a new one.
    private(set) var failedFlag: Int?
    private(set) var isBusy = false
    /// Counts failed changes: the name fields are made anew, so a refused name does not stay in its box.
    private(set) var revision = 0

    /// What the running change sends, and the names waiting for it to end.
    @ObservationIgnored private var sending: (flag: Int, name: String?)?
    @ObservationIgnored private var waiting: [CheckedContinuation<Void, Never>] = []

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
        defer { finish() }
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
        let isNamed = { (entry: WallCatalogEntry) in entry.name.caseInsensitiveCompare(name) == .orderedSame }
        // A name that was there before says nothing about a request without an answer.
        let wasThere = catalog?.entries.contains(where: isNamed) ?? false
        return await send(service) {
            try await $0.add(kind, wallId: wallId, name: name)
        } isDone: { read in
            !wasThere && read.entries.contains(where: isNamed)
        }
    }

    /// True when the instance has the change.
    func change(_ flag: Int, _ change: WallCatalogChange, with service: (any WallCatalogService)?) async -> Bool {
        // A name by itself comes from a field being left, which the running call causes by disabling it.
        let waits = isBusy && change.hidden == nil
        if waits {
            if let sending, sending == (flag, change.name) {
                return false
            }
            await turn()
            if own.first(where: { $0.flag == flag })?.name == change.name {
                return false
            }
        }
        if !isBusy {
            sending = (flag, change.name)
        }
        return await send(service, flag: flag, keepsFailure: waits) {
            try await $0.change(kind, wallId: wallId, flag: flag, change)
        } isDone: { read in
            read.entries.contains {
                $0.flag == flag && $0.name == (change.name ?? $0.name) && $0.hidden == (change.hidden ?? $0.hidden)
            }
        }
    }

    private func turn() async {
        while isBusy {
            await withCheckedContinuation { waiting.append($0) }
        }
    }

    private func finish() {
        isBusy = false
        sending = nil
        let next = waiting
        waiting = []
        next.forEach { $0.resume() }
    }

    /// `keepsFailure`: what the call before had to say stays unless this one fails too.
    private func send(
        _ service: (any WallCatalogService)?, flag: Int? = nil, keepsFailure: Bool = false,
        _ call: (any WallCatalogService) async throws -> WallCatalog, isDone: (WallCatalog) -> Bool
    ) async -> Bool {
        guard let service, !isBusy else {
            return false
        }
        isBusy = true
        if !keepsFailure {
            failure = nil
        }
        defer { finish() }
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
            failedFlag = flag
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
