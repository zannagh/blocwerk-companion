import UIKit

/// Whom a wall's page asks about its hold search and for the photo.
@MainActor
enum RecognitionSources {
    static func wall(_ id: UUID, client: APIClient?) -> RecognitionFeed.Ask? {
        guard let client else {
            return nil
        }
        return { try await client.recognition(.wall(id), attempt: $0, since: $1) }
    }

    /// Instead of the instance's photo.
    static var samplePhoto: UIImage? { nil }
}
