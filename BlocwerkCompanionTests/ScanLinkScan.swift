import Foundation
@testable import Blocwerk

/// One computed scan and one fake instance for a whole test.
@MainActor
final class ScanLinkScan {
    let server = FakeShapeServer()
    let client: APIClient
    let library: HoldScanLibrary
    let id: UUID
    /// A second library on the same scans, whose computation a test stands for.
    var computing: HoldScanLibrary?

    static let sampleLink = HoldScanLink(
        instance: "sample", host: "sample", wallId: UUID(), wallName: "The Attic", productId: UUID(),
        productName: "Crimp", sha256: "abc")

    init() throws {
        let root = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        let store = HoldScanStore(root: root)
        let item = try store.create(way: .looseObject, device: "iPhone", system: "26")
        try HoldModelSamples.model().write(to: item.folder.model)
        var record = item.record
        record.state = .computed
        try item.folder.write(record)
        try Data("x".utf8).write(to: item.folder.pictures.appending(path: "0001.heic"))
        for number in 2...HoldReconstruction.fewestPictures {
            try Data("x".utf8).write(to: item.folder.pictures.appending(path: "\(number).heic"))
        }
        library = HoldScanLibrary(store: store)
        id = record.id
        client = server.client()
    }

    var older: [HoldScanLink] {
        library.item(id)?.record.oldLinks ?? []
    }

    var linked: HoldScanLink? {
        library.item(id)?.record.link
    }

    /// Links through the pages' model, as a person does: the first wall, this product, its hold "3/4".
    func link(_ product: String, source: ScanLinkSource? = nil) async {
        let model = ScanLinkModel(scanId: id, library: library, source: source ?? .instance(client))
        await model.load()
        await model.pick(UUID(uuidString: product)!)
        model.memberId = UUID(uuidString: FakeShapeServer.member)
        await model.send()
    }
}
