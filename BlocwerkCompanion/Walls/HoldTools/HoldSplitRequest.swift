import Foundation

/// The body of a split: the stroke across the hold, the boulders that go to the smaller part, and where the panel
/// links go (left out: with the part most boulders use).
struct HoldSplitRequest: Encodable, Equatable, Sendable {
    let stroke: [NormalizedPoint]
    var bouldersOnSmallerPart: [UUID] = []
    var panelLinksToSmaller: Bool?

    private enum CodingKeys: String, CodingKey {
        case stroke, bouldersOnSmallerPart, panelLinksToSmaller
    }

    func encode(to encoder: any Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(stroke, forKey: .stroke)
        try c.encode(bouldersOnSmallerPart.map(WallPaths.id), forKey: .bouldersOnSmallerPart)
        try c.encodeIfPresent(panelLinksToSmaller, forKey: .panelLinksToSmaller)
    }
}
