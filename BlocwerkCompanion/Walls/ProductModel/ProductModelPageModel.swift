import Foundation
import Observation
import SwiftUI

/// The shape's page: the file loaded and read, and how it is turned.
@MainActor
@Observable
final class ProductModelPageModel {
    private(set) var state = ProductModelPageState.loading(slow: false)
    var orbit = ProductModelOrbit()
    private let slowAfter: Duration
    private let fetch: @Sendable () async throws -> Data
    private let makeRenderer: @Sendable (ProductModelMesh) async -> ProductModelRenderer?
    private let announce: @MainActor (String) -> Void

    /// A turn by button is a twelfth of a half circle, as on the website.
    static let step = Float.pi / 12

    init(
        slowAfter: Duration = .seconds(5),
        makeRenderer: @escaping @Sendable (ProductModelMesh) async -> ProductModelRenderer? = {
            await ProductModelRenderer.make(mesh: $0)
        },
        announce: @escaping @MainActor (String) -> Void = { AccessibilityNotification.Announcement($0).post() },
        fetch: @escaping @Sendable () async throws -> Data
    ) {
        self.slowAfter = slowAfter
        self.makeRenderer = makeRenderer
        self.announce = announce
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
        if case .shown(let renderer) = state {
            return ProductModelWords.size(renderer.mesh.size)
        }
        return nil
    }

    /// Called off by leaving the page; also what *Try again* does.
    func load() async {
        become(.loading(slow: false))
        let slow = Task { [slowAfter] in
            try await Task.sleep(for: slowAfter)
            if case .loading = state {
                become(.loading(slow: true))
            }
        }
        defer { slow.cancel() }
        do {
            let mesh = try await Self.read(try await fetch())
            // Before it counts as shown: an iPhone that cannot draw it says so, not an empty box.
            guard let renderer = await makeRenderer(mesh) else {
                throw ProductModelLoadError.damaged
            }
            try Task.checkCancellation()
            become(.shown(renderer))
        } catch {
            guard !Task.isCancelled, !(error is CancellationError) else {
                return
            }
            become(.failed(error as? ProductModelLoadError ?? .damaged))
        }
    }

    func turn(_ step: Int) {
        orbit.turn(across: Float(step) * Self.step, down: 0)
        announce(step < 0 ? ProductModelWords.turnedLeft : ProductModelWords.turnedRight)
    }

    /// Below zero sees more from above.
    func tip(_ step: Int) {
        orbit.turn(across: 0, down: Float(step) * Self.step)
        announce(step < 0 ? ProductModelWords.moreFromAbove : ProductModelWords.moreFromBelow)
    }

    func zoom(by factor: Float) {
        orbit.zoom(by: factor)
        announce(factor > 1 ? ProductModelWords.closer : ProductModelWords.farther)
    }

    private func become(_ next: ProductModelPageState) {
        state = next
        announce(status ?? ProductModelWords.shown)
    }

    @concurrent
    private static func read(_ data: Data) async throws -> ProductModelMesh {
        try ProductModelReader.read(data)
    }
}
