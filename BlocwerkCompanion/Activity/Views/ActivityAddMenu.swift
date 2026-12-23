import SwiftUI

/// The round accent "+" by the title: hangboard, pull-ups and the session.
struct ActivityAddMenu: View {
    let hasSession: Bool
    let startSession: () -> Void
    /// Opens the live session's wall; nil where there is nowhere to open it.
    var goToSession: (() -> Void)?
    let endSession: () -> Void
    /// Nil where the instance takes no climbs by grade.
    var logByGrade: (() -> Void)?

    var body: some View {
        Menu {
            NavigationLink(value: ActivityRoute.hangboard) { Label("Hangboard", systemImage: "timer") }
            NavigationLink(value: ActivityRoute.pullups) { Label("Pull-ups", systemImage: "figure.strengthtraining.traditional") }
            if hasSession {
                if let goToSession {
                    Button("Go to session", systemImage: "arrow.right.circle", action: goToSession)
                }
                Button("End session", systemImage: "stop.circle", role: .destructive, action: endSession)
            } else {
                Button("Start session", systemImage: "play.circle", action: startSession)
            }
            if let logByGrade {
                Button("Log by grade", systemImage: "square.grid.3x3", action: logByGrade)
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
