import Foundation

/// The line about the hold search of the first photo, as the instance words it.
struct PhotoStanding: Decodable, Equatable, Sendable {
    let text: String
    let busy: Bool
    let alert: Bool
    let canRetry: Bool

    init(text: String, busy: Bool = false, alert: Bool = false, canRetry: Bool = false) {
        (self.text, self.busy, self.alert, self.canRetry) = (text, busy, alert, canRetry)
    }

    private enum CodingKeys: String, CodingKey {
        case text, busy, alert, canRetry
    }

    /// Only the sentence has to be there.
    init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        text = try values.decode(String.self, forKey: .text)
        busy = try values.decodeIfPresent(Bool.self, forKey: .busy) ?? false
        alert = try values.decodeIfPresent(Bool.self, forKey: .alert) ?? false
        canRetry = try values.decodeIfPresent(Bool.self, forKey: .canRetry) ?? false
    }
}
