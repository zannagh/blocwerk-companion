import SwiftUI

/// A place where a recognition may run: the photo with the recognition drawing itself over it and the status below, for
/// a new wall and for Wall Training alike. Where the instance has nothing to watch, and until it has answered and the
/// photo is there, the place says what it said before there was this.
struct RecognitionWatch<Fallback: View>: View {
    let load: @MainActor () async -> UIImage?
    let ask: RecognitionFeed.Ask
    /// The reader may go on with the holds afterwards.
    let mayEdit: Bool
    let ways: RecognitionWays
    /// Told whether the live view is showing: the place then leaves its own photo away, and keeps this view after the end.
    let watched: (Bool) -> Void
    @ViewBuilder var fallback: () -> Fallback

    @Environment(\.accessibilityReduceMotion) private var reducesMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var model: RecognitionLiveModel?
    @State private var photo: UIImage?
    @State private var zoom: CGFloat = 1
    /// The photo's width without zoom.
    @State private var width: CGFloat = 0

    private var isWatching: Bool {
        model?.isWatching == true
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let model, let photo, isWatching {
                live(model, photo)
            } else {
                fallback()
            }
        }
        // Again when the view comes back: the first answer brings it to the state reached.
        .task(id: reducesMotion) {
            model = RecognitionLiveModel(isStill: reducesMotion, mayEdit: mayEdit)
        }
        // Not in the background; on the way back the model goes on from what it has.
        .task(id: RecognitionReadingKey(model: model.map(ObjectIdentifier.init), isActive: scenePhase == .active)) {
            if let model, scenePhase == .active {
                await model.run(RecognitionFeed.stream(memory: model.memory, ask))
            }
        }
        .onChange(of: mayEdit) { model?.mayEdit = mayEdit }
        .task(id: isWatching) {
            if isWatching, photo == nil {
                photo = await load()
            }
        }
        .onChange(of: isWatching && photo != nil) { _, isShown in watched(isShown) }
        .onChange(of: model?.announcement) { _, line in
            if let line {
                AccessibilityNotification.Announcement(line).post()
            }
        }
    }

    private func live(_ model: RecognitionLiveModel, _ photo: UIImage) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            ZoomableArea(
                aspect: photo.size.width / max(photo.size.height, 1), zoom: $zoom,
                onTap: { share, _ in model.tap(at: share) }
            ) { size in
                Image(uiImage: photo).resizable()
                    .overlay { RecognitionOverlay(model: model, size: size) }
                    .onChange(of: [size.width, width], initial: true) {
                        // Not the zoom above: that one stands still until a pinch is over.
                        if width > 0 {
                            model.drawn(at: size, zoom: size.width / width)
                        }
                    }
            }
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
            .clipShape(.rect(cornerRadius: BWRadius.card))
            .accessibilityElement()
            .accessibilityLabel("Your photo of the climbing wall")
            RecognitionStatusCard(model: model, ways: ways)
        }
        // Another model has drawn nothing yet.
        .id(ObjectIdentifier(model))
    }
}
