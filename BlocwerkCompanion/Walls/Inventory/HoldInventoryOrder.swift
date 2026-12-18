import Foundation

/// The web's string orders, so the app lists products and panels in the same order: by UTF-16 code unit, with or
/// without case (.NET's `Ordinal` and `OrdinalIgnoreCase`).
enum HoldInventoryOrder {
    /// Negative when `first` sorts before `second`, zero when they are the same, positive otherwise.
    static func ordinal(_ first: String, _ second: String) -> Int {
        for (left, right) in zip(first.utf16, second.utf16) where left != right {
            return Int(left) - Int(right)
        }
        return first.utf16.count - second.utf16.count
    }

    static func ignoringCase(_ first: String, _ second: String) -> Int {
        ordinal(first.uppercased(), second.uppercased())
    }

    static func sameIgnoringCase(_ first: String, _ second: String) -> Bool {
        ignoringCase(first, second) == 0
    }

    /// By manufacturer, then product name, both without case.
    static func byName(_ first: HoldsDocumentProduct, _ second: HoldsDocumentProduct) -> Int {
        let manufacturer = ignoringCase(first.manufacturer, second.manufacturer)
        return manufacturer != 0 ? manufacturer : ignoringCase(first.name, second.name)
    }
}
