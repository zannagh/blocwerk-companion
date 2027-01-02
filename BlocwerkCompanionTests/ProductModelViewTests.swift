import Foundation
import MetalKit
import SwiftUI
import Testing
@testable import Blocwerk

/// What the page says when it cannot draw, what VoiceOver is told, the fingers and the storage count.
@MainActor
struct ProductModelViewTests {
    private typealias Samples = ProductModelSamples

    private final class Said {
        var words: [String] = []
    }

    @Test func aViewThatCannotStartIsSaidAndNeverCountsAsShown() async throws {
        let glb = try Samples.glb()
        let said = Said()
        let model = ProductModelPageModel(makeRenderer: { _ in nil }, announce: { said.words.append($0) }) { glb }
        await model.load()
        #expect(model.status == "The 3D shape could not be shown.")
        #expect(!said.words.contains("3D shape shown."))
    }

    @Test func voiceOverHearsWhatHappens() async throws {
        let glb = try Samples.glb()
        let said = Said()
        let model = ProductModelPageModel(slowAfter: .milliseconds(10), announce: { said.words.append($0) }) {
            try await Task.sleep(for: .milliseconds(100))
            return glb
        }
        await model.load()
        model.turn(-1)
        #expect(said.words == [
            "Loading the 3D shape.", "Still loading. The connection is slow.", "3D shape shown.", "Turned left."
        ])
    }

    @Test func voiceOverHearsThatItFailed() async {
        let said = Said()
        let model = ProductModelPageModel(announce: { said.words.append($0) }) {
            throw ProductModelLoadError.failed
        }
        await model.load()
        #expect(said.words.last == "The 3D shape could not be loaded.")
    }

    @Test func turningTakesOneFinger() throws {
        let mesh = try ProductModelReader.read(try Samples.glb())
        let renderer = try #require(ProductModelRenderer(mesh: mesh))
        let coordinator = ProductModelStageCoordinator(renderer: renderer, orbit: .constant(ProductModelOrbit()))
        let view = MTKView()
        coordinator.addGestures(to: view)
        let pan = try #require(view.gestureRecognizers?.compactMap { $0 as? UIPanGestureRecognizer }.first)
        #expect(pan.maximumNumberOfTouches == 1)
    }

    @Test func offlineStorageCountsTheShapes() {
        let root = URL.temporaryDirectory.appending(path: "product-models-\(UUID().uuidString)")
        let store = ProductModelStore(partition: "p", root: root)
        let data = Data(count: 700)
        store.save(data, for: HTTPWallDataSource.sha256(data), since: store.generation)
        let none = ShaFileStore(folder: root.appending(path: "nothing"))
        let report = OfflineStorageReader.read(documents: none, images: none, models: store.folder)
        #expect(report.modelBytes == 700 && report.total == 700)
        #expect(!report.isEmpty)
    }
}
