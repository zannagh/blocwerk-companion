/// The two bundled variable fonts (SIL OFL 1.1, licences next to the files).
enum BWFontFace {
    /// Headings, brand, names.
    case bricolage
    /// Body and controls.
    case manrope

    var family: String {
        switch self {
        case .bricolage: "Bricolage Grotesque"
        case .manrope: "Manrope"
        }
    }
}
