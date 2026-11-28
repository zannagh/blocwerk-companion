import SwiftUI

struct ActivityRouteScreen: View {
    let route: ActivityRoute

    var body: some View {
        switch route {
        case .activity(let id): ActivityDetailView(activityId: id)
        case .hangboard: HangboardView()
        case .pullups: PullupsView()
        }
    }
}
