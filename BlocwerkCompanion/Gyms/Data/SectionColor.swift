import Foundation

/// The colours of a section's boulders: those of the hold palette, and `several` for a mixed one.
enum SectionColor {
    static let several = "several"
    static let keys = HoldPalette.all.map(\.key) + [several]

    static func name(_ key: String) -> String {
        key == several ? "Several colours" : HoldPalette.displayName(key)
    }
}
