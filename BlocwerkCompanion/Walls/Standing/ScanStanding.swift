import Foundation

/// The line about the newest 3D scan, as the instance words it. A step this app does not know is just a name.
struct ScanStanding: Decodable, Equatable, Sendable {
    let scanId: UUID?
    let step: String?
    let text: String
    let busy: Bool
    let alert: Bool
    let canStart: Bool
    /// The start button's word.
    let start: String?
    /// Another try cannot help: only another scan can. Never together with `canStart`; false from an older server.
    let scanAgain: Bool
    let checkModel: Bool
    let openUpdate: Bool
    let reviewWaits: Bool

    init(
        scanId: UUID? = nil, step: String? = nil, text: String, busy: Bool = false, alert: Bool = false,
        canStart: Bool = false, start: String? = nil, scanAgain: Bool = false, checkModel: Bool = false,
        openUpdate: Bool = false, reviewWaits: Bool = false
    ) {
        (self.scanId, self.step, self.text, self.busy, self.alert) = (scanId, step, text, busy, alert)
        (self.canStart, self.start, self.scanAgain, self.checkModel) = (canStart, start, scanAgain, checkModel)
        (self.openUpdate, self.reviewWaits) = (openUpdate, reviewWaits)
    }

    private enum CodingKeys: String, CodingKey {
        case scanId, step, text, busy, alert, canStart, start, scanAgain, checkModel, openUpdate, reviewWaits
    }

    /// Only the sentence has to be there.
    init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        func flag(_ key: CodingKeys) throws -> Bool {
            try values.decodeIfPresent(Bool.self, forKey: key) ?? false
        }
        scanId = try values.decodeIfPresent(UUID.self, forKey: .scanId)
        step = try values.decodeIfPresent(String.self, forKey: .step)
        text = try values.decode(String.self, forKey: .text)
        (busy, alert, canStart) = (try flag(.busy), try flag(.alert), try flag(.canStart))
        start = try values.decodeIfPresent(String.self, forKey: .start)
        scanAgain = try flag(.scanAgain)
        (checkModel, openUpdate, reviewWaits) = (try flag(.checkModel), try flag(.openUpdate), try flag(.reviewWaits))
    }
}
