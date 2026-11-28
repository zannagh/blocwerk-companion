import SwiftUI

struct ActivityRouteScreen: View {
    let route: ActivityRoute

    var body: some View {
        switch route {
        case .activity(let id, let day): ActivityDetailView(activityId: id, day: day)
        case .hangboard: HangboardView()
        case .pullups: PullupsView()
        }
    }
}
