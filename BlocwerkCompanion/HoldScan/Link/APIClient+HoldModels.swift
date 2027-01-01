import Foundation

/// A hold product's 3D shape on a wall (app API 1.27.0). Only the model is sent, never the scan's pictures.
extension APIClient {
    static func holdModelPath(wallId: UUID, productId: UUID, setMember: UUID?) -> String {
        let member = setMember.map { "?setMember=\(WallPaths.id($0))" } ?? ""
        return "\(WallPaths.wallHoldProduct(productId, wallId: wallId))/model\(member)"
    }

    /// Sends the shape; the answer is the product as the wall shows it then.
    func putHoldModel(_ glb: Data, wallId: UUID, productId: UUID, setMember: UUID?) async throws -> HoldProduct {
        let path = Self.holdModelPath(wallId: wallId, productId: productId, setMember: setMember)
        let answer = try await holdModelCall(path, method: "PUT", body: glb)
        return try DocumentDecoder.decode(HoldProduct.self, from: answer)
    }

    /// Takes the wall's own shape away.
    func removeHoldModel(wallId: UUID, productId: UUID, setMember: UUID?) async throws {
        let path = Self.holdModelPath(wallId: wallId, productId: productId, setMember: setMember)
        _ = try await holdModelCall(path, method: "DELETE", body: nil)
    }

    private func holdModelCall(_ path: String, method: String, body: Data?) async throws -> Data {
        let (answer, http) = try await response(
            path, method: method, body: body, contentType: "model/gltf-binary", timeout: 120)
        if http.statusCode == 401 {
            await onUnauthorized()
            throw APIError.unauthorized
        }
        guard (200..<300).contains(http.statusCode) else {
            if let message = RefusalMessage.read(from: answer) {
                throw APIError.rejected(message: message)
            }
            throw APIError.status(http.statusCode)
        }
        return answer
    }
}
