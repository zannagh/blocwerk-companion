import SwiftUI

/// The round accent "+" by the title, as the web's: the session, climbs by grade and a past session, then training, and
/// the session's end last.
struct ActivityAddMenu: View {
    let hasSession: Bool
    let startSession: () -> Void
    /// Opens the live session's wall; nil where there is nowhere to open it.
    var goToSession: (() -> Void)?
    let endSession: () -> Void
    /// Nil where the instance takes no climbs by grade.
    var logByGrade: (() -> Void)?
    /// Nil where the instance takes no climbs by grade.
    var logPastSession: (() -> Void)?

    var body: some View {
        Menu {
            Section {
                if !hasSession {
                    Button("Start session", systemImage: "play.circle", action: startSession)
                } else if let goToSession {
                    Button("Go to session", systemImage: "arrow.right.circle", action: goToSession)
                }
                if let logByGrade {
                    Button("Log by grade", systemImage: "square.grid.3x3", action: logByGrade)
                }
                if let logPastSession {
                    Button("Log a past session", systemImage: "clock.arrow.circlepath", action: logPastSession)
                }
            }
            Section {
                NavigationLink(value: ActivityRoute.hangboard) { Label("Hangboard", systemImage: "timer") }
                NavigationLink(value: ActivityRoute.pullups) { Label("Pull-ups", systemImage: "figure.strengthtraining.traditional") }
            }
            if hasSession {
                Section {
                    Button("End session", systemImage: "stop.circle", role: .destructive, action: endSession)
                }
            }
        } label: {
            Image(systemName: "plus")
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(.bwOnAccent)
                .frame(width: 44, height: 44)
                .background(.bwAccentFill, in: .circle)
                .bwShadow(.md)
        }
        .accessibilityLabel("Add training or session")
    }
}
