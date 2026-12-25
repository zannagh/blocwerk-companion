import Foundation
import Observation

/// Choosing a product: first its manufacturer, then the product; either may be new. `take` gets the choice, unless the
/// sheet was closed before the answer came.
@MainActor
@Observable
final class HoldProductPickerModel {
    static let manufacturerLimit = 64
    static let productLimit = 96

    private let source: HoldProductSource
    private let take: (HoldProduct) -> Void
    /// Nil while the manufacturer is chosen.
    private(set) var maker: HoldProductMaker?
    private var manufacturers: [HoldManufacturer]?
    private var products: [HoldProduct]?
    private(set) var typed = ""
    private(set) var isSending = false
    private(set) var failure: String?
    /// A choice was made: the sheet closes.
    private(set) var isDone = false
    private var isClosed = false
    /// The name whose sending failed, to send again.
    private var unsent: String?

    init(source: HoldProductSource, take: @escaping (HoldProduct) -> Void) {
        self.source = source
        self.take = take
    }

    /// The list of this step; nil until it is read.
    private var entries: [HoldProductEntry]? {
        maker == nil
            ? manufacturers?.map { HoldProductEntry(id: $0.id, name: $0.name) }
            : products?.map { HoldProductEntry(id: $0.id, name: $0.name) }
    }

    var shown: [HoldProductEntry] {
        (entries ?? []).filter { HoldProductMatch.matches($0.name, typed: typed) }
    }

    var newName: String? {
        entries.flatMap { HoldProductMatch.newName(typed: typed, among: $0.map(\.name)) }
    }

    var isLoading: Bool {
        entries == nil && failure == nil
    }

    func type(_ text: String) {
        typed = HoldProductMatch.limited(text, to: maker == nil ? Self.manufacturerLimit : Self.productLimit)
        // Another name: the failed one is not sent again.
        if unsent != nil {
            (unsent, failure) = (nil, nil)
        }
    }

    /// Reads this step's list. A new manufacturer has nothing to read.
    func load() async {
        let asked = maker
        failure = nil
        do {
            if let asked {
                if let id = asked.id {
                    let read = try await source.products(id)
                    products = asked == maker ? read : products
                }
            } else {
                manufacturers = try await source.manufacturers()
            }
        } catch is CancellationError {
            return
        } catch {
            if asked == maker {
                failure = HoldEditorText.productMessage(for: error)
            }
        }
    }

    func pick(_ entry: HoldProductEntry) {
        guard !isSending else {
            return
        }
        if maker == nil {
            choose(HoldProductMaker(id: entry.id, name: entry.name))
        } else if let product = products?.first(where: { $0.id == entry.id }) {
            finish(product)
        }
    }

    /// Takes a new name: a manufacturer is only noted, a product is added at once.
    func addNew() async {
        guard let name = newName else {
            return
        }
        if maker == nil {
            choose(HoldProductMaker(id: nil, name: name))
        } else {
            await send(name)
        }
    }

    func retry() async {
        if let unsent {
            await send(unsent)
        } else {
            await load()
        }
    }

    func back() {
        choose(nil)
    }

    func close() {
        isClosed = true
    }

    private func choose(_ next: HoldProductMaker?) {
        guard !isSending else {
            return
        }
        maker = next
        products = next != nil && next?.id == nil ? [] : nil
        typed = ""
        failure = nil
        unsent = nil
    }

    private func send(_ name: String) async {
        guard let maker, !isSending, !isClosed else {
            return
        }
        isSending = true
        failure = nil
        defer { isSending = false }
        do {
            finish(try await source.add(NewHoldProduct(manufacturer: maker.name, name: name)))
        } catch {
            unsent = name
            failure = HoldEditorText.productMessage(for: error)
        }
    }

    private func finish(_ product: HoldProduct) {
        guard !isClosed, !isDone else {
            return
        }
        isDone = true
        take(product)
    }
}
