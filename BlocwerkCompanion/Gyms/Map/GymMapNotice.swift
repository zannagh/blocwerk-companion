/// Something said above a gym's map, where the shut panel cannot hide it.
struct GymMapNotice: Equatable, Sendable {
    static let hidden = "This gym is hidden: only the people who run it see it, and nothing can be logged in it."

    let text: String
    var isError = true
}

extension GymMapNotice {
    /// What the signed-in gym's page has to say there.
    static func of(gym: Gym, error: String?, sectionsError: String? = nil, mapFailed: Bool) -> [GymMapNotice] {
        var notices = [error, sectionsError].compactMap { $0.map { GymMapNotice(text: $0) } }
        if mapFailed {
            notices.append(GymMapNotice(text: "The map could not be loaded."))
        }
        if gym.isHidden {
            notices.append(GymMapNotice(text: hidden, isError: false))
        }
        return notices
    }
}
