/// A saved hold as it was sent in updates whose answer never came: the instance may have any of these forms, or none.
struct UnansweredHold: Equatable, Sendable {
    private var forms: [EditedHold] = []

    init(_ hold: EditedHold) {
        forms = [hold]
    }

    mutating func add(_ hold: EditedHold) {
        if !forms.contains(hold) {
            forms.append(hold)
        }
    }

    /// `read` with every part that `now` has from one of the forms: what differs from it after that is somebody else's.
    func accounted(_ read: EditedHold, for now: EditedHold) -> EditedHold {
        var base = read
        for form in forms {
            for part in HoldPart.all where part.isSame(form, now) {
                part.copy(form, &base)
            }
        }
        return base
    }

    /// `read` without the parts that `hold` has back as they were read but that were sent otherwise in between: the instance
    /// may have the other value, so they have to be sent as well.
    func unsettled(_ read: EditedHold, for hold: EditedHold) -> EditedHold {
        var base = read
        for form in forms {
            for part in HoldPart.all where part.isSame(hold, read) && !part.isSame(form, read) {
                part.copy(form, &base)
            }
        }
        return base
    }
}
