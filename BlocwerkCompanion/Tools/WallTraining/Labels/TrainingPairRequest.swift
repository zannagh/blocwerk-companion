import Foundation

/// The body of a training merge: the wall tools' two holds, and the labels' stamp.
struct TrainingPairRequest: Encodable {
    let pair: HoldPairRequest
    let stamp: Int

    private enum CodingKeys: String, CodingKey {
        case stamp
    }

    func encode(to encoder: any Encoder) throws {
        try pair.encode(to: encoder)
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(stamp, forKey: .stamp)
    }
}
