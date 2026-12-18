import Foundation

/// One item of a document's list that may be unreadable: it decodes to nil instead of failing the whole document.
struct LenientDocumentItem<Value: Decodable>: Decodable {
    let value: Value?

    init(from decoder: any Decoder) throws {
        value = try? Value(from: decoder)
    }
}
