import SwiftUI

/// "Make training photos of this update?", where the app ends a wall update. Nothing shows unless the wall's owner
/// switched the wall's switch on and there is something to make.
struct TrainingUpdateOfferCard: View {
    @Environment(InstanceStore.self) private var instances
    @State private var model: TrainingWallModel

    init(wallId: UUID) {
        _model = State(initialValue: TrainingWallModel(wallId: wallId))
    }

    private var service: (any TrainingWallService)? {
        instances.client.map(HTTPWallTrainingService.init)
    }

    var body: some View {
        VStack(spacing: 0) {
            if let service, model.hasOffer {
                BWCard(title: "Make training photos of this update?") {
                    TrainingWallOfferSection(model: model, service: service)
                    if let failure = model.failure {
                        BWNotice(text: failure, kind: .danger)
                    }
                }
                .disabled(model.isBusy)
            }
        }
        .task {
            if let service {
                await model.offerAfterUpdate(service)
            }
        }
    }
}
