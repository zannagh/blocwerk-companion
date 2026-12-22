import SwiftUI

/// "Session in progress", with how long it has run, while a climbing session is open.
struct ActivitySessionNotice: View {
    let session: ClimbingSession

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            let minutes = max(0, Int(context.date.timeIntervalSince(session.startedAt) / 60))
            BWNotice(
                text: Self.title(of: session)
                    + " · \(ActivityFormat.minutes(Double(minutes)))",
                kind: .success)
        }
    }

    static func title(of session: ClimbingSession) -> String {
        if session.wallId == nil, session.gymId == nil {
            return "Session by grade in progress"
        }
        return "Session in progress" + (session.placeName.map { (session.gymId == nil ? " on " : " at ") + $0 } ?? "")
    }
}
