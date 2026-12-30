import Foundation

/// The reader's star on a gym and the filter left on its map: the device key's own, nobody else's.
extension APIGymService {
    /// Somebody who reads their usual scale neither gets nor clears a kept range of levels.
    private var seesLevels: Bool {
        GradeScalePreference.seesLevels(instance: cacheIdentity)
    }

    func setFavourite(_ favourite: Bool, of gymId: UUID) async throws {
        try await client.wordedAction("PUT", GymPaths.favourite(gymId), body: ["favourite": favourite])
    }

    func mapFilter(of gymId: UUID) async throws -> GymFilterMemory? {
        // Worded: a refusal with words (a gym no longer readable) is not a missing route.
        let data = try await client.wordedData("GET", GymPaths.mapFilter(gymId, levels: seesLevels), body: nil)
        guard !data.isEmpty else {
            return nil
        }
        return try DocumentDecoder.decode(GymFilterMemory.self, from: data)
    }

    func keepMapFilter(_ memory: GymFilterMemory?, of gymId: UUID) async throws {
        if let memory {
            try await client.wordedAction("PUT", GymPaths.mapFilter(gymId, levels: seesLevels), body: memory)
        } else {
            try await client.wordedAction("DELETE", GymPaths.mapFilter(gymId, levels: seesLevels))
        }
    }
}
