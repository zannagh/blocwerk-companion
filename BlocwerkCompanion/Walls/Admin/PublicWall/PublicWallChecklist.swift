/// The three points an owner confirms, each on its own, before a wall goes public. The words are the website's.
struct PublicWallChecklist: Equatable, Sendable {
    var visitorsSee = false
    var photosLookedOver = false
    var membersKnow = false

    var isComplete: Bool {
        visitorsSee && photosLookedOver && membersKnow
    }

    static let visitorsSeeText = "Anyone can read the wall's name, description, photos, holds and published boulders without an account, "
        + "and also the comments and what people set and climbed. Visitors can also open the wall's 3D scan if one is "
        + "available, and it can show more of the room than the cropped photo."
    static let photosText = "I looked over the wall's photos and panel photos: no person, face or private room is in them."
    /// The same point for a wall that is being made, which has one photo yet.
    static let newWallPhotoText = "I looked over the wall's photo: no person, face or private room is in it. I do the same for each "
        + "photo I add later."
    static let membersText = "The members know. They are named only if their own account allows it; everyone else appears under a made-up "
        + "name, with the text of their comments, or not at all if they chose that."
}
