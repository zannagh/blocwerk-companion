import Foundation

/// The two refusals of adding a gym that have a way on, in the instance's words.
enum GymAddRefusal: Error, Equatable {
    /// 403: at the limit, or not for this account. Suggesting the gym stays open.
    case notAllowed(String)
    /// 409: a gym of this name is listed in this town. Sending it again with `addAnyway` adds it.
    case listedAlready(String)
}
