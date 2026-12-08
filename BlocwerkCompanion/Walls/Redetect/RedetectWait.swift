import Foundation

/// A plan that is still running when the app stops waiting for it.
enum RedetectWait: Error {
    case tooLong
}
