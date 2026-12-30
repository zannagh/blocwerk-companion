import SwiftUI

/// The photo with the recognition drawing itself over it, and the status below. For a new wall and for Wall Training
/// alike. A place that gets no feed, from an older instance, keeps what it showed before instead of this.
struct RecognitionLiveView<Fallback: View>: View {
    let photo: UIImage
    /// Opens the feed: called again when the view comes back, which then begins with the backlog.
    let feed: @MainActor () -> AsyncStream<RecognitionBatch>
    var lookOver: (() -> Void)?
    var anotherPhoto: (() -> Void)?
    var addByHand: (() -> Void)?
    var watched: ((Bool) -> Void)?
    /// What the place showed before there was a live view: for an instance with nothing to watch.
    @ViewBuilder var fallback: () -> Fallback

    @Environment(\.accessibilityReduceMotion) private var reducesMotion
    @State private var model: RecognitionLiveModel?
    @State private var zoom: CGFloat = 1

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Until the instance has answered, the place says what it always said.
            if model?.isWatching == true {
                live
            } else {
                fallback()
            }
        }
        .task(id: reducesMotion) {
            // A new model for each look: the feed's backlog brings it to the state reached.
            let next = RecognitionLiveModel(isStill: reducesMotion)
            model = next
            await next.run(feed())
        }
        .onChange(of: model?.isWatching == true) { _, isWatching in watched?(isWatching) }
        .onChange(of: model?.announcement) { _, line in
            if let line {
                AccessibilityNotification.Announcement(line).post()
            }
        }
    }

    private var live: some View {
        VStack(alignment: .leading, spacing: BWSpace.l) {
            ZoomableArea(
                aspect: photo.size.width / max(photo.size.height, 1), zoom: $zoom,
                onTap: { share, _ in model?.tap(at: share) }
            ) { size in
                Image(uiImage: photo).resizable()
                    .overlay {
                        if let model {
                            RecognitionOverlay(model: model, size: size)
                        }
                    }
                    .onChange(of: size, initial: true) { model?.drawn(at: size, zoom: zoom) }
                    .onChange(of: model.map(ObjectIdentifier.init)) { model?.drawn(at: size, zoom: zoom) }
            }
            .clipShape(.rect(cornerRadius: BWRadius.card))
            .accessibilityElement()
            .accessibilityLabel("Your photo of the climbing wall")
            if let model {
                RecognitionStatusCard(
                    words: model.words, lookOver: lookOver, anotherPhoto: anotherPhoto, addByHand: addByHand)
            }
        }
    }
}
