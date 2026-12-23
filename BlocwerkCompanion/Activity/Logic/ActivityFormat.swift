import Foundation

/// The wording of the Activity pages, as the web page writes it.
enum ActivityFormat {
    /// `95` is `1h 35m`; under an hour it is `45m`.
    static func minutes(_ minutes: Double) -> String {
        let total = Int(minutes.rounded())
        return total >= 60 ? "\(total / 60)h \(total % 60)m" : "\(total)m"
    }

    /// `2 boulders · 1 hangboard · 1 pull-up · Home Wall`.
    static func meta(of activity: ActivitySummary) -> String {
        var parts: [String] = []
        if activity.boulderCount > 0 {
            parts.append("\(activity.boulderCount) boulder\(activity.boulderCount == 1 ? "" : "s")")
        }
        if activity.hangboardCount > 0 {
            parts.append("\(activity.hangboardCount) hangboard")
        }
        if activity.pullupCount > 0 {
            parts.append("\(activity.pullupCount) pull-up\(activity.pullupCount == 1 ? "" : "s")")
        }
        var text = parts.isEmpty ? "no items" : parts.joined(separator: " · ")
        if let wall = activity.wallName {
            text += " · \(wall)"
        } else if let gym = activity.gymName {
            text += " · TopLogger · \(gym)"
        }
        return text
    }

    static func intensity(_ intensity: Int) -> String {
        switch intensity {
        case 0: "No activity"
        case 1: "Light session"
        case 2: "Moderate session"
        case 3: "Hard session"
        case 4: "Intense session"
        default: ""
        }
    }

    /// `6 sets, 42 s in all +5 kg`: the time is the whole over all sets.
    static func hangboard(_ session: HangboardSession) -> String {
        let seconds = Int(session.durationSeconds.rounded())
        return inSets(session.sets, "\(seconds) s") + weight(session.additionalWeightKg)
    }

    static func pullups(_ session: PullupSession) -> String {
        weight(session.additionalWeightKg).trimmingCharacters(in: .whitespaces)
    }

    /// `3 sets, 15 reps in all`: the repetitions of all sets.
    static func pullupName(_ session: PullupSession) -> String {
        inSets(session.sets, session.repetitions == 1 ? "1 rep" : "\(session.repetitions) reps")
    }

    /// As the web says a total over the sets (its TrainingText).
    private static func inSets(_ sets: Int, _ total: String) -> String {
        sets == 1 ? "1 set, \(total)" : "\(sets) sets, \(total) in all"
    }

    /// ` +5 kg` or nothing.
    static func weight(_ kilograms: Double) -> String {
        kilograms > 0 ? " +\(kilograms.formatted(.number.precision(.fractionLength(0...1)))) kg" : ""
    }

    static func tries(_ count: Int, of what: String = "tries") -> String? {
        count > 1 ? "\(count) \(what)" : nil
    }

    /// `Friday, 28 Nov 2026`, as the web heads a day; the calendar day itself, so GMT whatever the zone.
    static func dayTitle(_ day: CalendarDay) -> String {
        formatted(day.date, "EEEE, d MMM yyyy", in: .gmt)
    }

    static func rowDate(_ day: CalendarDay, withYear: Bool) -> String {
        formatted(day.date, withYear ? "EEE, dd MMM yyyy" : "EEE, dd MMM", in: .gmt)
    }

    static func formatted(_ date: Date, _ format: String, in zone: TimeZone = .current) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = zone
        formatter.dateFormat = format
        return formatter.string(from: date)
    }

    static func clock(_ seconds: TimeInterval) -> String {
        let tenths = Int(seconds * 10)
        return seconds >= 60 ? "\(tenths / 600):" + String(format: "%02d", tenths / 10 % 60) + ".\(tenths % 10)"
            : "\(tenths / 10).\(tenths % 10)s"
    }

    static func total(seconds: Double) -> String {
        seconds >= 60 ? "\(Int(seconds / 60))m \(Int(seconds) % 60)s" : "\(Int(seconds.rounded()))s"
    }
}
