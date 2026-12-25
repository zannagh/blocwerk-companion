import Foundation
import Testing
@testable import Blocwerk

/// The product sheet: its two lists, what it offers as new, adding, failures, and a sheet closed early.
@MainActor
struct HoldProductPickerTests {
    private let samples = HoldProductSamples()

    private func picker(_ source: HoldProductSource? = nil) async -> HoldProductPickerModel {
        let picker = HoldProductPickerModel(source: source ?? samples.source) { [samples] product in
            samples.taken.withLock { $0.append(product) }
        }
        await picker.load()
        return picker
    }

    private var chosen: [HoldProduct] {
        samples.taken.withLock { $0 }
    }

    /// The picker at the products of the one manufacturer.
    private func atProducts(_ source: HoldProductSource? = nil) async throws -> HoldProductPickerModel {
        let picker = await picker(source)
        picker.pick(try #require(picker.shown.first))
        await picker.load()
        return picker
    }

    @Test func theListsNarrowAndATapTakes() async throws {
        let picker = await picker()
        #expect(picker.shown.map(\.name) == ["EuroHolds"] && picker.newName == nil)
        picker.type("euro")
        #expect(picker.shown.map(\.name) == ["EuroHolds"] && picker.newName == "euro")
        picker.pick(try #require(picker.shown.first))
        #expect(picker.typed.isEmpty && picker.isLoading)
        await picker.load()
        picker.type("crimp set2")
        #expect(picker.shown.map(\.name) == ["Crimp Set 2"] && picker.newName == nil)
        picker.pick(try #require(picker.shown.first))
        #expect(chosen == [HoldProductSamples.crimp] && picker.isDone)
    }

    @Test func aNewManufacturerSendsNothingUntilTheProductIsAdded() async {
        let picker = await picker()
        picker.type("New Co")
        await picker.addNew()
        await picker.load()
        #expect(picker.maker == HoldProductMaker(id: nil, name: "New Co") && picker.shown.isEmpty && !picker.isLoading)
        #expect(samples.asked.withLock { $0 } == ["manufacturers"])
        picker.type(String(repeating: "x", count: 120))
        #expect(picker.typed.count == HoldProductPickerModel.productLimit)
        picker.type("Volume")
        await picker.addNew()
        #expect(samples.asked.withLock { $0.last } == "add New Co/Volume")
        #expect(chosen.map(\.name) == ["Volume"] && picker.isDone)
    }

    @Test func aFailedReadIsTriedAgain() async {
        samples.failure.withLock { $0 = .status(500) }
        let picker = await picker()
        #expect(picker.failure == "The instance could not be reached." && !picker.isLoading && picker.newName == nil)
        samples.failure.withLock { $0 = nil }
        await picker.retry()
        #expect(picker.failure == nil && picker.shown.count == 1)
    }

    @Test func aRefusedAddKeepsItsWordsAndIsTriedAgain() async throws {
        let picker = try await atProducts()
        picker.type("Volume")
        samples.failure.withLock { $0 = .rejected(message: "Not that name.") }
        await picker.addNew()
        #expect(picker.failure == "Not that name." && !picker.isSending && chosen.isEmpty)
        samples.failure.withLock { $0 = nil }
        await picker.retry()
        #expect(chosen.map(\.name) == ["Volume"])
    }

    /// The answer of an add that was under way when the sheet closed changes nothing.
    @Test func aSheetClosedEarlyTakesNothing() async throws {
        let gate = AsyncStream.makeStream(of: Void.self)
        let inner = samples.source
        let source = HoldProductSource(
            manufacturers: inner.manufacturers, products: inner.products, product: inner.product,
            add: { new in
                for await _ in gate.stream {
                    break
                }
                return try await inner.add(new)
            })
        let picker = try await atProducts(source)
        picker.type("Volume")
        let adding = Task { await picker.addNew() }
        while !picker.isSending {
            await Task.yield()
        }
        // No second tap while it is sent.
        picker.pick(HoldProductEntry(id: HoldProductSamples.jug.id, name: "Big Jug"))
        picker.close()
        gate.continuation.yield()
        await adding.value
        #expect(chosen.isEmpty && !picker.isDone)
    }
}
