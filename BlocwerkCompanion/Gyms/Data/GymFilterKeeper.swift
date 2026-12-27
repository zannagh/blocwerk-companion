import Foundation

/// Keeps the filter left on one gym's map: on the instance, and on this iPhone (by gym, in the same shape) for an instance
/// without the routes, so that the map behaves the same.
@MainActor
struct GymFilterKeeper {
    let gymId: UUID
    let service: any GymService
    var defaults: UserDefaults = .standard

    /// Nil when none is kept. A read that failed says nothing: the map is then shown unfiltered.
    func read() async -> GymFilterMemory? {
        guard isOnInstance else {
            return local
        }
        do {
            return try await service.mapFilter(of: gymId)
        } catch APIError.status(404) {
            GymRouteSupport.shared.noteMissing(.mapFilter, in: service)
            return local
        } catch {
            return nil
        }
    }

    /// An empty filter is not kept: it is forgotten.
    func keep(_ memory: GymFilterMemory?) async {
        let kept = memory.flatMap { $0.isEmpty ? nil : $0 }
        if isOnInstance {
            do {
                try await service.keepMapFilter(kept, of: gymId)
                return
            } catch APIError.status(404) {
                GymRouteSupport.shared.noteMissing(.mapFilter, in: service)
            } catch {
                return
            }
        }
        local = kept
    }

    private var isOnInstance: Bool {
        GymRouteSupport.shared.isOffered(.mapFilter, by: service)
    }

    private var key: String { "gymMapFilter.\(gymId.uuidString.lowercased())" }

    private var local: GymFilterMemory? {
        get { defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(GymFilterMemory.self, from: $0) } }
        nonmutating set { defaults.set(newValue.flatMap { try? JSONEncoder().encode($0) }, forKey: key) }
    }
}
