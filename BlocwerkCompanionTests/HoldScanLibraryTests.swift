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
        let library = HoldScanLibrary(store: store, freeSpace: { nil }) { _, _ in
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
        let library = HoldScanLibrary(store: store, freeSpace: { nil }) { _, _ in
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
        let library = HoldScanLibrary(store: store, freeSpace: { nil }) { item, _ in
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

    @Test func aFailedSecondTryKeepsTheModel() async throws {
        defer { try? FileManager.default.removeItem(at: store.root) }
        let id = try scan()
        var runs = 0
        let library = HoldScanLibrary(store: store, freeSpace: { nil }) { item, _ in
            runs += 1
            if runs > 1 {
                throw HoldScanError.notPlaced
            }
            try Data([1]).write(to: item.folder.model)
            try FileManager.default.createDirectory(at: item.folder.checkpoint, withIntermediateDirectories: true)
            return (Self.result, [])
        }
        library.compute([id])
        try await until { library.item(id)?.hasModel == true }
        let item = try #require(library.item(id))
        #expect(!FileManager.default.fileExists(atPath: item.folder.checkpoint.path))
        #expect(item.bytes > 12)

        library.compute([id])

        try await until { library.item(id)?.record.problem != nil }
        #expect(library.item(id)?.hasModel == true)
        #expect(library.item(id)?.record.result == Self.result)
    }

    @Test func aNearlyFullIPhoneComputesNothing() async throws {
        defer { try? FileManager.default.removeItem(at: store.root) }
        let ids = [try scan(), try scan()]
        var runs = 0
        let library = HoldScanLibrary(store: store, freeSpace: { 1_260_000_000 }) { _, _ in
            runs += 1
            return (Self.result, [])
        }

        library.compute(ids)

        try await until { library.errorMessage != nil }
        #expect(runs == 0)
        #expect(!library.isComputing)
        #expect(library.item(ids[0])?.record.state == .captured)
        #expect(library.item(ids[0])?.record.problem == library.errorMessage)
        #expect(library.errorMessage?.hasPrefix("Computing a model needs 5") == true)
    }

    @Test func theLineGoesOnAfterARestartButNotWithTheOneThatRan() async throws {
        defer { try? FileManager.default.removeItem(at: store.root) }
        let ran = try scan()
        let waited = try scan()
        store.write(HoldScanLine(waiting: [waited, UUID()], running: ran))
        let library = HoldScanLibrary(store: store, freeSpace: { nil }) { _, _ in (Self.result, []) }

        library.resume()

        try await until { library.item(waited)?.hasModel == true && !library.isComputing }
        #expect(library.item(ran)?.hasModel == false)
        #expect(library.item(ran)?.record.problem == HoldScanLibrary.endedTheApp)
        #expect(store.readLine() == HoldScanLine())
    }

    /// As a scan of build 7 whose computation crashed: nothing of it is lost, and one tap computes it.
    @Test func aScanThatEndedTheAppIsKeptAndComputedOnlyWhenAsked() async throws {
        defer { try? FileManager.default.removeItem(at: store.root) }
        let id = try scan()
        let folder = HoldScanFolder(url: store.root.appending(path: id.uuidString))
        // A checkpoint may be what ended the app, so the next try starts without it.
        try FileManager.default.createDirectory(at: folder.checkpoint, withIntermediateDirectories: true)
        store.write(HoldScanLine(running: id))
        var runs = 0
        let library = HoldScanLibrary(store: store, freeSpace: { nil }) { _, _ in
            runs += 1
            return (Self.result, [])
        }

        library.resume()
        library.resume()

        #expect(!library.isComputing)
        #expect(runs == 0)
        let item = try #require(library.item(id))
        #expect(item.record.state == .captured)
        #expect(item.pictures == HoldReconstruction.fewestPictures)
        #expect(item.canCompute)
        #expect(item.record.problem == HoldScanLibrary.endedTheApp)
        #expect(!FileManager.default.fileExists(atPath: folder.checkpoint.path))

        library.compute([id])
        try await until { library.item(id)?.hasModel == true }
        #expect(library.item(id)?.record.problem == nil)
    }

    @Test func theLineIsSavedWhileComputing() async throws {
        defer { try? FileManager.default.removeItem(at: store.root) }
        let first = try scan()
        let second = try scan()
        let library = HoldScanLibrary(store: store, freeSpace: { nil }) { _, _ in
            try await Task.sleep(for: .seconds(60))
            return (Self.result, [])
        }

        library.compute([first, second])
        try await until { library.progress?.id == first }
        #expect(store.readLine() == HoldScanLine(waiting: [second], running: first))
        // Ended in the background, both go on.
        library.appWasHidden()
        #expect(store.readLine() == HoldScanLine(waiting: [first, second]))
        // In front again, an end of the app is the computation's fault again.
        library.appIsBack()
        #expect(store.readLine() == HoldScanLine(waiting: [second], running: first))
        library.stop()

        try await until { !library.isComputing }
        #expect(store.readLine() == HoldScanLine())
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
