import Foundation

/// Ids in the captured fixtures (the browser harness's seeded world, read as its dev owner).
enum WallFixtureIDs {
    /// "Wide": two panels, the multi-panel boulder and three logging boulders.
    static let wide = UUID(uuidString: "5c97d764-de30-4729-876a-057113711c6a")!
    /// "Pinky To(e) Pinky", 6B, holds on both of Wide's panels; the owner logged one attempt.
    static let pinky = UUID(uuidString: "745cf9e7-78cd-40b7-bc70-6ce9f2e76e8e")!
    /// "Variants": a family of boulders on outlined holds.
    static let variants = UUID(uuidString: "6fd7fe28-6c22-4633-898a-1ffacbee0399")!
    /// "Social": comments, an archived boulder and a draft.
    static let social = UUID(uuidString: "135a4a53-91ba-447f-9e41-7446dcf50491")!
}
