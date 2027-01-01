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
        let (answer, status) = try await holdModelCall(path, method: "PUT", body: glb)
        try Self.check(answer, status: status)
        return try DocumentDecoder.decode(HoldProduct.self, from: answer)
    }

    /// Takes the wall's own shape away, if it is still the one of `sha256`; false when it is not.
    func removeHoldModel(wallId: UUID, productId: UUID, setMember: UUID?, sha256: String) async throws -> Bool {
        let path = Self.holdModelPath(wallId: wallId, productId: productId, setMember: setMember)
        let (answer, status) = try await holdModelCall(
            path, method: "DELETE", body: nil, headers: ["If-Match": "\"\(sha256)\""])
        if status == 409 {
            return false
        }
        try Self.check(answer, status: status)
        return true
    }

    private func holdModelCall(
        _ path: String, method: String, body: Data?, headers: [String: String] = [:]
    ) async throws -> (Data, Int) {
        let (answer, http) = try await response(
            path, method: method, body: body, contentType: "model/gltf-binary", headers: headers, timeout: 120)
        if http.statusCode == 401 {
            await onUnauthorized()
            throw APIError.unauthorized
        }
        return (answer, http.statusCode)
    }

    private static func check(_ answer: Data, status: Int) throws {
        guard (200..<300).contains(status) else {
            if let message = RefusalMessage.read(from: answer) {
                throw APIError.rejected(message: message)
            }
            throw APIError.status(status)
        }
    }
}
