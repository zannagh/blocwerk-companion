import Foundation

/// The boulders signed off over the fixtures, so the sample's `boulder-meta` no longer marks them.
actor StubSignedOffBoulders {
    static let shared = StubSignedOffBoulders()

    private(set) var ids: Set<UUID> = []

    func add(_ id: UUID) {
        ids.insert(id)
    }
}
