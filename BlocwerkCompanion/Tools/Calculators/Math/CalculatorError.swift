import Foundation

/// A refused input, with the sentence the web calculators show.
struct CalculatorError: LocalizedError, Equatable {
    let message: String

    var errorDescription: String? { message }

    init(_ message: String) {
        self.message = message
    }
}
