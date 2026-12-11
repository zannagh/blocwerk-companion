import Foundation

/// What a finished update left for the look-over (`lookOver` of the run; absent when the wall is not flagged).
struct UpdateRunLookOver: Decodable, Equatable, Sendable {
    var openFindings = 0

    private enum CodingKeys: String, CodingKey {
        case openFindings
    }

    init(openFindings: Int) {
        self.openFindings = openFindings
    }

    init(from decoder: any Decoder) throws {
        openFindings = try decoder.container(keyedBy: CodingKeys.self).decodeIfPresent(Int.self, forKey: .openFindings) ?? 0
    }
}
