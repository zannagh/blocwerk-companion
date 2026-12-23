import SwiftUI

/// Wall Settings › Requests: how many people asked to join, and the way to them. No card when nobody
/// waits or is blocked.
struct JoinRequestsCard: View {
    @Environment(InstanceStore.self) private var instances
    @State private var model: JoinRequestsModel

    init(wallId: UUID) {
        _model = State(initialValue: JoinRequestsModel(wallId: wallId))
    }

    var body: some View {
        // Something is always there for the read to hang on to.
        VStack(spacing: 0) {
            if model.isShown {
                BWCard(title: "Requests") {
                    NavigationLink {
                        JoinRequestsPage(model: model)
                    } label: {
                        SettingsLinkRow(title: Self.summary(model.requests?.count, readFailed: model.readFailed))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .task { await model.load(from: JoinRequestServices.current(instances: instances)) }
    }

    static func summary(_ count: Int?, readFailed: Bool) -> String {
        switch count {
        case nil where readFailed: "Requests could not be loaded"
        case nil, 0: "Nobody is waiting"
        case 1: "1 person wants to join"
        case let count?: "\(count) people want to join"
        }
    }
}
