import SwiftUI

/// The round accent "+" by the title: hangboard, pull-ups and the session.
struct ActivityAddMenu: View {
    let hasSession: Bool
    let startSession: () -> Void
    let endSession: () -> Void

    var body: some View {
        Menu {
            NavigationLink(value: ActivityRoute.hangboard) { Label("Hangboard", systemImage: "timer") }
            NavigationLink(value: ActivityRoute.pullups) { Label("Pull-ups", systemImage: "figure.strengthtraining.traditional") }
            if hasSession {
                Button("End session", systemImage: "stop.circle", role: .destructive, action: endSession)
            } else {
                Button("Start session", systemImage: "play.circle", action: startSession)
            }
        } label: {
            Image(systemName: "plus")
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(.bwOnAccent)
                .frame(width: 44, height: 44)
                .background(.bwAccent, in: .circle)
                .bwShadow(.md)
        }
        .accessibilityLabel("Add training or session")
    }
}
