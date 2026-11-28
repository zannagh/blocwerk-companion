import UIKit

/// The name the server shows for this iPhone ("iPhone: <name>"), at most 64 characters.
enum DeviceName {
    static let maxLength = 64

    @MainActor
    static var current: String {
        clean(UIDevice.current.name)
    }

    static func clean(_ name: String) -> String {
        let printable = name.unicodeScalars.filter { !CharacterSet.controlCharacters.contains($0) }
        let trimmed = String(String.UnicodeScalarView(printable))
            .trimmingCharacters(in: .whitespacesAndNewlines)
        // The server counts UTF-16 units, so an emoji takes two of the 64.
        var short = ""
        for character in trimmed where short.utf16.count + character.utf16.count <= maxLength {
            short.append(character)
        }
        return short.isEmpty ? "iPhone" : short
    }
}
