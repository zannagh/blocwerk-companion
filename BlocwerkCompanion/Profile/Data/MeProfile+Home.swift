import Foundation

extension MeProfile {
    var homePlace: HomePlace? {
        homeGym.id.map(HomePlace.gym) ?? homeWallId.map(HomePlace.wall)
    }

    /// The home as the instance leaves it after `patch`: one set clears the other.
    func home(after patch: ProfilePatch) -> (wallId: UUID?, gym: ProfileHomeGym) {
        var home = (wallId: homeWallId, gym: homeGym)
        switch patch.homeWall {
        case .absent: break
        case .clear: home.wallId = nil
        case .set(let id): home = (id, homeGym == .unsupported ? .unsupported : .none)
        }
        switch patch.homeGym {
        case .absent: break
        case .clear: home.gym = .none
        case .set(let id): home = (nil, .gym(id))
        }
        return home
    }
}

extension ProfilePatch {
    /// Makes `place` the home. For none, only the one that is set is cleared: an older instance refuses the gym's field.
    static func home(_ place: HomePlace?, instead old: HomePlace?) -> ProfilePatch {
        switch (place, old) {
        case (.wall(let id), _): ProfilePatch(homeWall: .set(id))
        case (.gym(let id), _): ProfilePatch(homeGym: .set(id))
        case (nil, .gym): ProfilePatch(homeGym: .clear)
        case (nil, _): ProfilePatch(homeWall: .clear)
        }
    }
}
