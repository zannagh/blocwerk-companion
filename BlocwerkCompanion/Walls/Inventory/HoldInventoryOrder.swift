import Foundation

/// The web's string orders, so the app lists products and panels in the same order and filters the same: by UTF-16
/// code unit, with or without case (.NET's `Ordinal` and `OrdinalIgnoreCase`).
enum HoldInventoryOrder {
    /// Negative when `first` sorts before `second`, zero when they are the same, positive otherwise.
    static func ordinal(_ first: String, _ second: String) -> Int {
        compare(Array(first.utf16), Array(second.utf16))
    }

    /// As `ordinal`, with each character mapped to its upper case on its own, as .NET does: "ß" stays "ß" (it is not
    /// "SS"), so "Straße" and "STRASSE" differ here as they do on the web.
    static func ignoringCase(_ first: String, _ second: String) -> Int {
        compare(upper(first), upper(second))
    }

    /// The UTF-16 units of `text` with every scalar in upper case where that is one scalar; otherwise the scalar is
    /// kept. `String.uppercased()` would map one character to several ("ß" to "SS").
    private static func upper(_ text: String) -> [UInt16] {
        var units: [UInt16] = []
        for scalar in text.unicodeScalars {
            let mapped = String(scalar).uppercased().unicodeScalars
            units.append(contentsOf: String(mapped.count == 1 ? mapped : String(scalar).unicodeScalars).utf16)
        }
        return units
    }

    private static func compare(_ first: [UInt16], _ second: [UInt16]) -> Int {
        for (left, right) in zip(first, second) where left != right {
            return Int(left) - Int(right)
        }
        return first.count - second.count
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
