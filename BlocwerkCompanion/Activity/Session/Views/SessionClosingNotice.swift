import SwiftUI

/// "Still climbing?" in the last half hour before the instance closes the session for inactivity.
struct SessionClosingNotice: View {
    let closesAt: Date?
    let keep: () async -> Void

    @State private var isKeeping = false

    static let lead: TimeInterval = 1_800

    var body: some View {
        if let closesAt {
            TimelineView(.periodic(from: .now, by: 30)) { context in
                if Self.shows(closesAt, at: context.date) {
                    content(closesAt)
                }
            }
        }
    }

    static func shows(_ closesAt: Date, at now: Date) -> Bool {
        closesAt > now && closesAt.timeIntervalSince(now) <= lead
    }

    private func content(_ closesAt: Date) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.l) {
            BWNotice(text: "Still climbing? Without a new go this session ends at \(ActivityFormat.formatted(closesAt, "HH:mm")).")
            Button("Still climbing") {
                Task {
                    isKeeping = true
                    await keep()
                    isKeeping = false
                }
            }
            .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
            .disabled(isKeeping)
        }
    }
}
