import Foundation

/// Reads what was typed in a number field ("12.5" or "12,5").
enum CalculatorNumber {
    static func parse(_ text: String) -> Double? {
        Double(text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: "."))
    }

    /// Every field as a number, or the web's sentence for a field that is empty or not a number.
    static func all(_ texts: [String]) throws -> [Double] {
        try texts.map { text in
            guard let value = parse(text), value.isFinite else {
                throw CalculatorError("Enter a number in every field.")
            }
            return value
        }
    }
}
