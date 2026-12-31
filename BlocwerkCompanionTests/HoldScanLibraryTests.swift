@testable import Blocwerk
import Foundation
import Testing

/// The line of scans to compute, with a stand-in for Apple's computation.
@MainActor
struct HoldScanLibraryTests {
    private let store = HoldScanStore(
        root: .temporaryDirectory.appending(path: "HoldScanLibraryTests-\(UUID().uuidString)"))

    @Test func aFailedScanIsComputedAgainWithTheOthers() async throws {
        defer { try? FileManager.default.removeItem(at: store.root) }
        let id = try scan()
        var runs = 0
        let library = HoldScanLibrary(store: store) { _, _ in
            runs += 1
            if runs == 1 {
                throw HoldScanError.notPlaced
            }
            return (Self.result, [])
        }

        library.compute([id])
        try await until { library.item(id)?.record.state == .failed(HoldScanError.notPlaced.localizedDescription) }
        try await until { !library.isComputing }
        library.computeAll()

        try await until { library.item(id)?.hasModel == true }
    }

    @Test func aStopInTheBackgroundIsNoFailure() async throws {
        defer { try? FileManager.default.removeItem(at: store.root) }
        let id = try scan()
        var runs = 0
        weak var running: HoldScanLibrary?
        let library = HoldScanLibrary(store: store) { _, _ in
            runs += 1
            if runs == 1 {
                running?.appWasHidden()
                throw HoldScanError.stopped("The GPU is not available in the background.")
            }
            return (Self.result, [])
        }
        running = library

        library.compute([id])

        try await until { library.item(id)?.hasModel == true }
        #expect(runs == 2)
    }

    @Test func aScanAskedForWhileTheStoppedOneEndsIsComputed() async throws {
        defer { try? FileManager.default.removeItem(at: store.root) }
        let first = try scan()
        let second = try scan()
        let library = HoldScanLibrary(store: store) { item, _ in
            if item.id == first {
                try? await Task.sleep(for: .seconds(60))
                // Ends a while after the stop, as Apple's computation does.
                await Task { try? await Task.sleep(for: .milliseconds(200)) }.value
                throw CancellationError()
            }
            return (Self.result, [])
        }

        library.compute([first])
        try await until { library.progress?.id == first }
        library.stop()
        library.compute([second])

        try await until { library.item(second)?.hasModel == true }
        #expect(library.item(first)?.record.state == .captured)
    }

    private static let result = HoldScanResult(pictures: 12, size: [0.1, 0.1, 0.1], triangles: 1, modelBytes: 1)

    private func scan() throws -> UUID {
        let item = try store.create(way: .wallGuide, device: "iPhone18,1", system: "26.1")
        for number in 1...HoldReconstruction.fewestPictures {
            try Data([1]).write(to: item.folder.pictures.appending(path: "\(number).heic"))
        }
        return item.id
    }

    private func until(_ condition: () -> Bool) async throws {
        for _ in 0..<500 where !condition() {
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(condition())
    }
}
