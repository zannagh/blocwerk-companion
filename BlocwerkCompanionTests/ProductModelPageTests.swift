import Foundation
import Testing
import simd
@testable import Blocwerk

/// The page's states and words, where a button shows, and the turning.
@MainActor
struct ProductModelPageTests {
    private typealias Samples = ProductModelSamples

    private let wallId = UUID()
    private var ref: ProductModelRef {
        ProductModelRef(
            wallId: wallId, productId: UUID(), setMember: nil, sha256: String(repeating: "a", count: 64),
            name: "Jug", member: nil)
    }

    @Test func loadsAndShows() async throws {
        let glb = try Samples.glb()
        let model = ProductModelPageModel { glb }
        await model.load()
        guard case .shown(let renderer) = model.state else {
            Issue.record("not shown: \(model.state)")
            return
        }
        #expect(renderer.mesh.indices.count == 6)
        #expect(model.status == nil)
        #expect(model.size == "20.0 x 20.0 x 0.0 cm")
    }

    @Test func saysItIsSlowThenThatItFailed() async throws {
        let model = ProductModelPageModel(slowAfter: .milliseconds(20)) {
            try await Task.sleep(for: .milliseconds(300))
            throw ProductModelLoadError.failed
        }
        #expect(model.status == "Loading the 3D shape.")
        let loading = Task { await model.load() }
        try await Task.sleep(for: .milliseconds(150))
        #expect(model.status == "Still loading. The connection is slow.")
        await loading.value
        #expect(model.status == "The 3D shape could not be loaded.")
        #expect(model.canRetry)
    }

    @Test(arguments: [
        (ProductModelLoadError.notSaved, "Not saved on this iPhone yet. Open it once with a network."),
        (.gone, "This 3D shape is no longer there."), (.damaged, "The 3D shape could not be shown.")
    ])
    func saysWhy(error: ProductModelLoadError, words: String) async {
        let model = ProductModelPageModel { throw error }
        await model.load()
        #expect(model.status == words)
    }

    @Test func retryLoadsAgain() async throws {
        let glb = try Samples.glb()
        let calls = ProductModelCallCounter()
        let model = ProductModelPageModel {
            if await calls.next() == 1 {
                throw ProductModelLoadError.failed
            }
            return glb
        }
        await model.load()
        #expect(model.canRetry)
        await model.load()
        #expect(model.status == nil)
    }

    @Test func leavingWhileItLoadsSaysNothing() async throws {
        let model = ProductModelPageModel {
            try await Task.sleep(for: .seconds(30))
            return Data()
        }
        let loading = Task { await model.load() }
        try await Task.sleep(for: .milliseconds(20))
        loading.cancel()
        await loading.value
        #expect(!model.canRetry)
    }

    @Test func turningByButtonsIsAStepOfTheWebsites() {
        let model = ProductModelPageModel { Data() }
        model.turn(1)
        #expect(abs(model.orbit.theta - .pi / 12) < 1e-6)
        model.turn(-1)
        model.turn(-1)
        #expect(abs(model.orbit.theta + .pi / 12) < 1e-6)
    }

    @Test func theViewStartsAndStopsWhereTheWebsitesDoes() {
        var orbit = ProductModelOrbit()
        // The camera sits at (0, 1.2 r, 3.4 r) and looks at the middle.
        #expect(simd_distance(orbit.eye(radius: 1), [0, 1.2, 3.4]) < 1e-5)
        orbit.zoom(by: 100)
        #expect(orbit.distance == 1.5)
        orbit.zoom(by: 0.001)
        #expect(orbit.distance == 8)
        orbit.turn(across: 0, down: 10)
        #expect(abs(orbit.phi - (.pi - 0.05)) < 1e-6)
        orbit.turn(across: 0, down: -10)
        #expect(abs(orbit.phi - 0.05) < 1e-6)
    }

    @Test func aButtonOnlyWhereThereIsAModel() {
        let member = UUID()
        var product = HoldsDocumentProduct(
            id: UUID(), manufacturer: "M", name: "Jug", buyUrl: nil, imageSha: nil,
            set: [HoldProductSetHold(id: member, name: "A")])
        #expect(ProductModelRef.all(of: product, wallId: wallId).isEmpty)
        product.models = [
            HoldProductModel(setMember: member, sha256: String(repeating: "b", count: 64), ownOfThisWall: false),
            HoldProductModel(setMember: UUID(), sha256: "../../etc", ownOfThisWall: false)
        ]
        let refs = ProductModelRef.all(of: product, wallId: wallId)
        #expect(refs.map(\.title) == ["Jug, A"])
        #expect(refs.first?.button == "3D A")
        // The editor asks for the shape of the hold picked; none of another one of the set.
        #expect(ProductModelRef.of(product, wallId: wallId, setMember: member).count == 1)
        #expect(ProductModelRef.of(product, wallId: wallId, setMember: nil).isEmpty)
    }

    @Test func onlyASignedInReaderIsOfferedThem() {
        let origin = URL(string: "https://blocwerk.app")!
        #expect(HTTPWallDataSource(client: APIClient(baseURL: origin)).productModels != nil)
        #expect(PublicWallDataSource(wallId: wallId).productModels == nil)
        let demo = ShareTokenWallDataSource(instance: origin, wallId: wallId, name: "Demo", token: "t")
        #expect(demo.productModels == nil)
    }
}
