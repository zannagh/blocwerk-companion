import Foundation

/// The reader's star on a gym and the filter left on its map: the device key's own, nobody else's.
extension APIGymService {
    func setFavourite(_ favourite: Bool, of gymId: UUID) async throws {
        try await client.wordedAction("PUT", GymPaths.favourite(gymId), body: ["favourite": favourite])
    }

    func mapFilter(of gymId: UUID) async throws -> GymFilterMemory? {
        let (data, answer) = try await client.checkedResponse(GymPaths.mapFilter(gymId), method: "GET")
        guard answer.statusCode != 204, !data.isEmpty else {
            return nil
        }
        return try DocumentDecoder.decode(GymFilterMemory.self, from: data)
    }

    func keepMapFilter(_ memory: GymFilterMemory?, of gymId: UUID) async throws {
        if let memory {
            try await client.send(GymPaths.mapFilter(gymId), method: "PUT", body: JSONEncoder().encode(memory))
        } else {
            try await client.send(GymPaths.mapFilter(gymId), method: "DELETE")
        }
    }
}
