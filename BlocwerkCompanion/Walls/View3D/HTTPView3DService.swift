import Foundation

/// The 3D routes for a device key. The key signs only these two calls; the viewer URL they return is what the web
/// view loads, so the key never reaches the web content.
struct HTTPView3DService: View3DService {
    let client: APIClient

    func status(_ wallId: UUID) async throws -> View3DStatus {
        let data = try await client.send(path(wallId), method: "GET")
        return try DocumentDecoder.decode(View3DAvailability.self, from: data).status
    }

    func session(_ wallId: UUID, boulderId: UUID?) async throws -> View3DSession {
        // `{ boulderId }` for a boulder's holds, `{}` for the wall.
        let body = try JSONEncoder().encode(boulderId.map { ["boulderId": WallPaths.id($0)] } ?? [:])
        let data = try await client.send(path(wallId) + "/session", method: "POST", body: body)
        return try DocumentDecoder.decode(View3DSession.self, from: data)
    }

    private func path(_ wallId: UUID) -> String {
        "/api/v1/walls/\(WallPaths.id(wallId))/view3d"
    }
}
