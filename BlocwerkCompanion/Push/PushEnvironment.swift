import Foundation

/// Which Apple push gateway this build's device token belongs to, as the server's `environment` field: builds run from
/// Xcode are signed for development (`sandbox`), TestFlight and App Store builds for `production`.
enum PushEnvironment: String, Encodable, Sendable {
    case production
    case sandbox

    static var current: PushEnvironment {
        #if DEBUG
        .sandbox
        #else
        .production
        #endif
    }
}
