/// The body of `PUT /api/v1/walls/{w}/public`. Going public carries the owner's three confirmations; going private none.
struct PublicWallChange: Encodable, Equatable, Sendable {
    let isPublic: Bool
    let visitorsSeeTheWall: Bool?
    let photosLookedOver: Bool?
    let settersAgreed: Bool?

    static let makePrivate = PublicWallChange(isPublic: false, visitorsSeeTheWall: nil, photosLookedOver: nil, settersAgreed: nil)

    static func makePublic(_ checklist: PublicWallChecklist) -> PublicWallChange {
        PublicWallChange(
            isPublic: true, visitorsSeeTheWall: checklist.visitorsSee, photosLookedOver: checklist.photosLookedOver,
            settersAgreed: checklist.membersKnow)
    }
}
