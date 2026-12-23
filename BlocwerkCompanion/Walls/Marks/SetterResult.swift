import Foundation

/// The saved boulder of a setter write's answer, as far as the app reads it.
struct SetterResult: Decodable {
    let notice: String?
}
