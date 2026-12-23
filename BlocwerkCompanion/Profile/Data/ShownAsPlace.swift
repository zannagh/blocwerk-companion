import Foundation

/// The two places a person answers "what do others see of you" for, each on its own.
enum ShownAsPlace: Sendable {
    case publicWalls
    case gyms

    var text: ShownAsText {
        self == .publicWalls ? .publicWalls : .gyms
    }

    var field: ProfileField {
        self == .publicWalls ? .publicSharing : .gymSharing
    }

    /// The answer that holds, as the instance said.
    func answer(in profile: MeProfile) -> ShownAs? {
        self == .publicWalls ? profile.shownOnPublicWalls : profile.shownInGyms
    }

    func patch(_ answer: ShownAs) -> ProfilePatch {
        self == .publicWalls ? ProfilePatch(shownOnPublicWalls: answer) : ProfilePatch(shownInGyms: answer)
    }
}
