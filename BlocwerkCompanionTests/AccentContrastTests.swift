import Foundation
import Testing
@testable import Blocwerk

/// White letters on a filled accent surface stay readable in both modes, and nothing fills a surface with the bright
/// accent that is for text and lines.
struct AccentContrastTests {
    private func luminance(_ hex: UInt32) -> Double {
        let parts = [16, 8, 0].map { Double((hex >> UInt32($0)) & 0xFF) / 255 }
            .map { $0 <= 0.04045 ? $0 / 12.92 : pow(($0 + 0.055) / 1.055, 2.4) }
        return 0.2126 * parts[0] + 0.7152 * parts[1] + 0.0722 * parts[2]
    }

    private func contrastWithWhite(_ hex: UInt32) -> Double {
        1.05 / (luminance(hex) + 0.05)
    }

    @Test func whiteOnTheFillHoldsAA() {
        for hex in [BWAccent.fill.light, BWAccent.fill.dark, BWAccent.fillPressed.light, BWAccent.fillPressed.dark] {
            #expect(contrastWithWhite(hex) >= 4.5, "white on \(String(hex, radix: 16)) is \(contrastWithWhite(hex))")
        }
    }

    @Test func theBrightDarkAccentIsNotForFillsUnderWhiteLetters() {
        // The reason for the fill token: white on #ff5a75 is about 3:1.
        #expect(contrastWithWhite(0xFF5A75) < 4.5)
    }

    @Test func noSurfaceIsFilledWithTheBrightAccent() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "BlocwerkCompanion")
        let files = try #require(FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil))
        let bare = try Regex(#"bwAccent(?![A-Za-z])"#)
        var found: [String] = []
        for case let file as URL in files where file.pathExtension == "swift" {
            let lines = try String(contentsOf: file, encoding: .utf8).components(separatedBy: "\n")
            for (number, line) in lines.enumerated()
            where (line.contains(".background(") || line.contains("colors: [")) && line.contains(bare) {
                found.append("\(file.lastPathComponent):\(number + 1)")
            }
        }
        #expect(found.isEmpty, "filled with .bwAccent, which is for text and lines; use .bwAccentFill: \(found)")
    }
}
