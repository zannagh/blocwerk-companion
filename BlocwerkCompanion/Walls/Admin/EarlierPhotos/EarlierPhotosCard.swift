import SwiftUI

/// Wall Settings › Earlier photos: the way to the list. No card on a server without it.
struct EarlierPhotosCard: View {
    @Environment(InstanceStore.self) private var instances
    @State private var model: EarlierPhotosModel

    init(wallId: UUID) {
        _model = State(initialValue: EarlierPhotosModel(wallId: wallId))
    }

    var body: some View {
        // Something is always there for the read to hang on to.
        VStack(spacing: 0) {
            if model.photos != nil {
                BWCard(title: "Earlier photos") {
                    NavigationLink {
                        EarlierPhotosPage(model: model)
                    } label: {
                        SettingsLinkRow(title: "Photos an update has replaced")
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .task { await model.load(from: EarlierPhotoServices.current(instances: instances)) }
    }
}
