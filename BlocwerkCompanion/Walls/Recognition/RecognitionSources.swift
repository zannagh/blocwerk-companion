import UIKit

/// Whom a wall's page asks about its hold search and for the photo: the instance, or in a debug build a made-up one.
@MainActor
enum RecognitionSources {
    static func wall(_ id: UUID, client: APIClient?) -> RecognitionFeed.Ask? {
        #if DEBUG
        if let sample = DebugLaunch.recognition {
            return { try sample.answer(attempt: $0, since: $1) }
        }
        #endif
        guard let client else {
            return nil
        }
        return { try await client.recognition(.wall(id), attempt: $0, since: $1) }
    }

    static var samplePhoto: UIImage? {
        #if DEBUG
        DebugLaunch.recognition.map { RecognitionSamplePhoto.image(of: $0.wall) }
        #else
        nil
        #endif
    }
}
