import Foundation

struct APIGalleryWriteService: GalleryWriteService {
    let client: APIClient

    func deletePhoto(wallId: UUID, imageId: UUID) async throws {
        try await client.send("/api/v1/walls/\(WallPaths.id(wallId))/gallery/\(WallPaths.id(imageId))", method: "DELETE")
    }

    func deleteClip(at place: BoulderPlace, boulderId: UUID, videoId: UUID) async throws {
        let path = "\(place.path(of: boulderId))/beta-videos/\(WallPaths.id(videoId))"
        try await client.send(path, method: "DELETE")
    }
}

/// Debug fixtures: nothing is deleted.
struct FixtureGalleryWriteService: GalleryWriteService {
    func deletePhoto(wallId: UUID, imageId: UUID) async throws {}
    func deleteClip(at place: BoulderPlace, boulderId: UUID, videoId: UUID) async throws {}
}

enum GalleryWriteServices {
    @MainActor
    static func current(instances: InstanceStore) -> (any GalleryWriteService)? {
        if DebugLaunch.usesWallFixtures {
            return FixtureGalleryWriteService()
        }
        return instances.client.map { APIGalleryWriteService(client: $0) }
    }

    static func message(for error: any Error, what: String) -> String {
        if case APIError.status(let status) = error, status == 403 || status == 404 {
            return "You can't delete this \(what)."
        }
        return "Could not delete the \(what). Check your connection and try again."
    }
}
