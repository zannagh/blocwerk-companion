import Foundation

/// One shape's file: kept on this iPhone, else read from the instance's model route with the app's sign-in, checked
/// against its SHA-256 and then kept.
struct ProductModelLoader: Sendable {
    /// As long as the website's viewer waits.
    static let timeout: TimeInterval = 30
    /// For the whole download, however steadily it trickles in.
    static let longest = Duration.seconds(60)
    /// What the network says when this iPhone has no connection at all.
    private static let noConnection: Set<URLError.Code> = [
        .notConnectedToInternet, .dataNotAllowed, .internationalRoamingOff
    ]

    let client: APIClient
    let store: ProductModelStore
    var longest = Self.longest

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
        guard HTTPWallDataSource.sha256(data) == shape.sha256 else {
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
            answer = try await client.cappedResponse(
                path, headers: ["Accept": "model/gltf-binary"], silence: Self.timeout, longest: longest,
                maxBytes: ProductModelReader.maxBytes)
        } catch let error as URLError {
            try Task.checkCancellation()
            throw Self.noConnection.contains(error.code) ? ProductModelLoadError.notSaved : .failed
        } catch ResponseLimitError.tooLarge {
            throw ProductModelLoadError.damaged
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
