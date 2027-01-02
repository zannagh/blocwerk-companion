import Foundation
import Observation

/// The shape's page: the file loaded and read, and how it is turned.
@MainActor
@Observable
final class ProductModelPageModel {
    private(set) var state = ProductModelPageState.loading(slow: false)
    var orbit = ProductModelOrbit()
    private let slowAfter: Duration
    private let fetch: @Sendable () async throws -> Data

    /// A turn by button is a twelfth of a half circle, as on the website.
    static let step = Float.pi / 12

    init(slowAfter: Duration = .seconds(5), fetch: @escaping @Sendable () async throws -> Data) {
        self.slowAfter = slowAfter
        self.fetch = fetch
    }

    /// What to say instead of the shape; nil once it is on screen.
    var status: String? {
        switch state {
        case .loading(let slow): slow ? ProductModelWords.slow : ProductModelWords.loading
        case .shown: nil
        case .failed(let error): ProductModelWords.failure(error)
        }
    }

    var canRetry: Bool {
        if case .failed = state {
            return true
        }
        return false
    }

    var size: String? {
        if case .shown(let mesh) = state {
            return ProductModelWords.size(mesh.size)
        }
        return nil
    }

    /// Called off by leaving the page; also what *Try again* does.
    func load() async {
        state = .loading(slow: false)
        let slow = Task { [slowAfter] in
            try await Task.sleep(for: slowAfter)
            if case .loading = state {
                state = .loading(slow: true)
            }
        }
        defer { slow.cancel() }
        do {
            let mesh = try await Self.read(try await fetch())
            try Task.checkCancellation()
            state = .shown(mesh)
        } catch {
            guard !Task.isCancelled, !(error is CancellationError) else {
                return
            }
            state = .failed(error as? ProductModelLoadError ?? .damaged)
        }
    }

    func turn(_ step: Int) {
        orbit.turn(across: Float(step) * Self.step, down: 0)
    }

    @concurrent
    private static func read(_ data: Data) async throws -> ProductModelMesh {
        try ProductModelReader.read(data)
    }
}
