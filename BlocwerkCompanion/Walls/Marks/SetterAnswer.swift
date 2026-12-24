import Foundation

/// The part of an applied setter write's answer the app reads: the sentence about a boulder saved differently.
struct SetterAnswer: Decodable {
    let result: SetterResult
}
