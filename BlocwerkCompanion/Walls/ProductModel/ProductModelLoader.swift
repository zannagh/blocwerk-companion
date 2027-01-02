import Foundation

/// One shape's file: kept on this iPhone, else read from the instance's model route with the app's sign-in, checked
/// against its SHA-256 and then kept.
struct ProductModelLoader: Sendable {
    /// As long as the website's viewer waits.
    static let timeout: TimeInterval = 30

    let client: APIClient
    let store: ProductModelStore

    /// The one address a shape is read from.
    static func path(for shape: ProductModelRef) -> String {
        "\(WallPaths.wallHoldProduct(shape.productId, wallId: shape.wallId))/model?v=\(shape.sha256)"
    }

    @concurrent
    func data(for shape: ProductModelRef) async throws -> Data {
        if let kept = store.data(for: shape.sha256) {
            return kept
        }
        let began = store.generation
        let data = try await fetched(Self.path(for: shape))
        guard data.count <= ProductModelReader.maxBytes, HTTPWallDataSource.sha256(data) == shape.sha256 else {
            throw ProductModelLoadError.damaged
        }
        // Left while it was on its way: nothing of it stays.
        try Task.checkCancellation()
        store.save(data, for: shape.sha256, since: began)
        return data
    }

    private func fetched(_ path: String) async throws -> Data {
        let answer: (Data, HTTPURLResponse)
        do {
            answer = try await client.response(
                path, method: "GET", headers: ["Accept": "model/gltf-binary"], timeout: Self.timeout)
        } catch let error as URLError {
            try Task.checkCancellation()
            throw error.code == .cancelled ? ProductModelLoadError.failed : .notSaved
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw ProductModelLoadError.failed
        }
        switch answer.1.statusCode {
        case 200:
            return answer.0
        case 401:
            await client.onUnauthorized()
            throw ProductModelLoadError.failed
        case 404:
            throw ProductModelLoadError.gone
        default:
            throw ProductModelLoadError.failed
        }
    }
}
