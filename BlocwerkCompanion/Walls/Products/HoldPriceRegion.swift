import Foundation

/// The regions a price is said for, as the documents name them and the website labels them.
enum HoldPriceRegion: String, CaseIterable, Sendable {
    case eu = "Eu"
    case switzerland = "Switzerland"
    case unitedKingdom = "UnitedKingdom"
    case usa = "Usa"

    var label: String {
        switch self {
        case .eu: "EU"
        case .switzerland: "Switzerland"
        case .unitedKingdom: "United Kingdom"
        case .usa: "USA"
        }
    }

    /// The phone's region where prices are said for it, else the EU.
    static func of(_ locale: Locale) -> HoldPriceRegion {
        switch locale.region?.identifier {
        case "CH": .switzerland
        case "GB": .unitedKingdom
        case "US": .usa
        default: .eu
        }
    }
}
