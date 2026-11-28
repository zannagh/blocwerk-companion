import Foundation

/// Times as the web app's offline client writes them: "3m ago" and so on for the last week, then the date.
enum RelativeTime {
    static func text(_ moment: Date, now: Date = .now, calendar: Calendar = .current) -> String {
        let seconds = now.timeIntervalSince(moment)
        let days = seconds / 86_400
        switch seconds {
        case ..<60: return "just now"
        case ..<3_600: return "\(Int(seconds / 60))m ago"
        case ..<86_400: return "\(Int(seconds / 3_600))h ago"
        default:
            if days < 1.5 {
                return "yesterday"
            }
            if days < 7 {
                return "\(Int(days))d ago"
            }
            return moment.formatted(.dateTime.month(.abbreviated).day().locale(Locale(identifier: "en_US")))
        }
    }

    /// "Nov 28, 2026".
    static func date(_ moment: Date) -> String {
        moment.formatted(.dateTime.month(.abbreviated).day().year().locale(Locale(identifier: "en_US")))
    }
}
