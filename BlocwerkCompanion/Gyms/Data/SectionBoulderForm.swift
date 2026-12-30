import Foundation

/// What is entered about a boulder of a section, for adding one and for changing one.
struct SectionBoulderForm {
    static let nameLimit = 64
    static let ruleLimit = 200

    var color: String?
    private(set) var grade: SetterGradeChoice
    var setOn: CalendarDay?
    var name = "" {
        didSet { name = String(name.prefix(Self.nameLimit)) }
    }
    var rule = "" {
        didSet { rule = String(rule.prefix(Self.ruleLimit)) }
    }
    /// Who says what it is like; nil where the form does not ask.
    var tagger: SectionTagger?
    private(set) var tags: Set<SectionTag> = []
    private var tagsWereTouched = false
    private let isNew: Bool
    private var gradeWasPicked = false
    /// The gym's levels to pick from; nil where it grades by Font and V alone.
    private(set) var levels: [GradeLevel]?
    private(set) var levelId: UUID?
    private var openedLevelId: UUID?
    private var openedGrade: String?
    /// Its place on the gym's map.
    private(set) var place: GymMapPoint?
    private(set) var placeWasTouched = false

    /// A new boulder, which opens on `setOn`.
    init(usesFont: Bool, setOn: CalendarDay? = nil, levels: [GradeLevel]? = nil) {
        isNew = true
        self.levels = levels
        grade = SetterGradeChoice(opened: nil)
        grade.usesFont = usesFont
        self.setOn = setOn
    }

    /// A boulder to change. One called by its colour has no name of its own.
    init(of boulder: SectionBoulderDetail, usesFont: Bool) {
        isNew = false
        color = boulder.holdColor
        levels = boulder.levels
        openedLevelId = boulder.level?.id
        levelId = openedLevelId
        // A level's rough grade is not the boulder's own, so it is not shown as picked.
        openedGrade = boulder.level?.exact == false ? nil : boulder.grade
        grade = SetterGradeChoice(opened: openedGrade)
        grade.usesFont = usesFont
        setOn = boulder.setOn
        name = boulder.holdColor.map(SectionColor.name) == boulder.name ? "" : boulder.name
        rule = boulder.rule ?? ""
        tags = Set(boulder.tags?.gym ?? [])
        place = boulder.place
    }

    var isNewBoulder: Bool { isNew }

    /// All that a new boulder needs; an old one may have no grade.
    var isComplete: Bool {
        color != nil && (!isNew || (levels == nil ? grade.grade != nil : levelId != nil))
    }

    var hasNameOrRule: Bool {
        !name.isEmpty || !rule.isEmpty
    }

    /// A climber who has said three can only take off.
    var tagsAreFull: Bool {
        tagger == .climber && tags.count >= SectionStyleChoice.most
    }

    /// What a climber's new boulder is voted to be, which is not part of the input.
    var said: SectionStyleChoice? {
        tagger == .climber && !tags.isEmpty ? SectionStyleChoice(tags) : nil
    }

    mutating func toggle(_ tag: SectionTag) {
        guard tags.contains(tag) || !tagsAreFull else {
            return
        }
        tags.formSymmetricDifference([tag])
        tagsWereTouched = true
    }

    /// Another place on the map; nil takes it off.
    mutating func put(_ spot: GymMapPoint?) {
        (place, placeWasTouched) = (spot, true)
    }

    /// Nil, with levels only, takes the boulder's own grade off: it is as rough as its level.
    mutating func pick(grade label: String?) {
        grade.label = label
        gradeWasPicked = true
    }

    /// Another level leaves the grade picked before behind; back on the opened one, the form is as it was.
    mutating func pick(level id: UUID) {
        guard id != levelId else {
            return
        }
        choose(level: id)
    }

    /// The levels as the instance has them now; a picked one it no longer offers is let go. Without a picked level, or
    /// with the gym's own grades off, a picked grade stays.
    mutating func offer(_ found: [GradeLevel]?) {
        levels = found
        guard let found else {
            return
        }
        if !found.contains(where: { $0.id == openedLevelId }) {
            openedLevelId = nil
        }
        if let levelId, !found.contains(where: { $0.id == levelId }) {
            choose(level: openedLevelId)
        }
    }

    private mutating func choose(level id: UUID?) {
        levelId = id
        let font = grade.usesFont
        grade = SetterGradeChoice(opened: id != nil && id == openedLevelId ? openedGrade : nil)
        grade.usesFont = font
        gradeWasPicked = false
    }

    /// Shows the other scale. That alone changes no grade.
    mutating func show(font: Bool) {
        grade.usesFont = font
    }

    /// Empties the form for the next boulder of the same set: the day, the scale and who fills it in stay.
    mutating func next() {
        let kept = tagger
        self = SectionBoulderForm(usesFont: grade.usesFont, setOn: setOn, levels: levels)
        tagger = kept
    }

    /// Nil without a colour. The grade of a boulder that is changed goes along only when it was picked here, and its place
    /// only when it was moved: the old one may lie outside the section on a newer map, and would undo somebody else's.
    func input(requestId: UUID? = nil) -> SectionBoulderInput? {
        let word = tagger == .gym && tagsWereTouched ? SectionStyleChoice(tags) : nil
        return color.map {
            SectionBoulderInput(
                clientRequestId: requestId, grade: sentGrade, levelId: sentLevelId, holdColor: $0,
                name: Self.trimmed(name), setOn: setOn, rule: Self.trimmed(rule), styles: word?.styles,
                holdTypes: word?.holdTypes, place: placeWasTouched ? place : nil,
                clearPlace: !isNew && placeWasTouched && place == nil ? true : nil)
        }
    }

    private var sentGrade: String? {
        isNew || gradeWasPicked ? grade.grade : nil
    }

    /// Only a picked level, or the one a picked grade belongs to: sent with an unchanged boulder and no grade it would
    /// make an exact one rough.
    private var sentLevelId: UUID? {
        guard levels != nil else {
            return nil
        }
        return isNew || levelId != openedLevelId || gradeWasPicked ? levelId : nil
    }

    private static func trimmed(_ text: String) -> String? {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? nil : text
    }
}
