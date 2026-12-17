import Foundation

/// Which `ModerationService` the screens use: the sample with the captured fixtures, else the active instance's.
enum ModerationServices {
    @MainActor
    static func current(instances: InstanceStore) -> (any ModerationService)? {
        if DebugLaunch.usesWallFixtures {
            return FixtureModerationService.shared
        }
        return instances.client.map { HTTPModerationService(client: $0) }
    }

    /// What a failed report, block or unblock says.
    static func message(for error: any Error, doing what: String) -> String {
        switch error {
        case APIError.rejected(let message): message
        case APIError.rateLimited: "Too many tries. Try again later."
        case APIError.unauthorized, ModerationStoreError.noAccount: "Sign in again to \(what)."
        case APIError.status(404): "This is not there any more."
        case APIError.status: "The instance could not \(what) now. Try again later."
        default: "This needs a connection to the instance. Try again when you are online."
        }
    }
}
