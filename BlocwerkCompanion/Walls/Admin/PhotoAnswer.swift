import Foundation

/// The answer to a photo upload: the new photo's sha.
struct PhotoAnswer: Decodable, Sendable {
    let photoSha: String
}
