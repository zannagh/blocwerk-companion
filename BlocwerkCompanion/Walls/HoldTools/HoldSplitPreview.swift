import Foundation

/// What cutting a hold along a stroke would do (`POST …/holds/{h}/split/preview`); a cut that does not work says why.
struct HoldSplitPreview: Decodable, Equatable, Sendable {
    let refusal: String?
    let larger: HoldToolOutline?
    let smaller: HoldToolOutline?
    /// The boulders on the hold; each stays on the larger part unless picked for the smaller one.
    let boulders: [HoldSplitBoulder]
    var panelLinks = 0

    private enum CodingKeys: String, CodingKey {
        case refusal, larger, smaller, boulders, panelLinks
    }

    init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        refusal = try c.decodeIfPresent(String.self, forKey: .refusal)
        larger = try c.decodeIfPresent(HoldToolOutline.self, forKey: .larger)
        smaller = try c.decodeIfPresent(HoldToolOutline.self, forKey: .smaller)
        boulders = try c.decodeIfPresent([HoldSplitBoulder].self, forKey: .boulders) ?? []
        panelLinks = try c.decodeIfPresent(Int.self, forKey: .panelLinks) ?? 0
    }
}
