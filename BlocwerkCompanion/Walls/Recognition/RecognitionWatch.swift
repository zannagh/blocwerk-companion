import SwiftUI

/// A place where a recognition may run: the live view over its photo where the instance has something to watch, and
/// what the place said before there was one otherwise, and until the photo is there.
struct RecognitionWatch<Fallback: View>: View {
    let load: @MainActor () async -> UIImage?
    let ask: RecognitionFeed.Ask
    /// Whether the live view is showing: the place then leaves its own photo away.
    var watched: ((Bool) -> Void)?
    @ViewBuilder var fallback: () -> Fallback

    @State private var photo: UIImage?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let photo {
                RecognitionLiveView(
                    photo: photo, feed: { RecognitionFeed.stream(ask) }, watched: watched, fallback: fallback)
            } else {
                fallback()
            }
        }
        .task { photo = await load() }
    }
}
