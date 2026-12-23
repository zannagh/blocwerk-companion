import Foundation

/// `shownOnPublicWalls` and `shownInGyms`: what others see of a person in one place.
enum ShownAs: String, CaseIterable, Identifiable, Codable, Sendable {
    case nothing
    case madeUp
    case name

    var id: Self { self }

    var title: String {
        switch self {
        case .nothing: "Nothing"
        case .madeUp: "My activity under a made-up name"
        case .name: "My name"
        }
    }
}

/// The synthesized `Codable` of `MeProfile` picks this up: an answer this app does not know reads like no field.
extension KeyedDecodingContainer {
    func decodeIfPresent(_ type: ShownAs.Type, forKey key: Key) throws -> ShownAs? {
        try decodeIfPresent(String.self, forKey: key).flatMap(ShownAs.init(rawValue:))
    }
}
