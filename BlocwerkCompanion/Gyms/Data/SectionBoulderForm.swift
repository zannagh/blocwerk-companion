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

    /// A new boulder, which opens on `setOn`.
    init(usesFont: Bool, setOn: CalendarDay? = nil) {
        isNew = true
        grade = SetterGradeChoice(opened: nil)
        grade.usesFont = usesFont
        self.setOn = setOn
    }

    /// A boulder to change. One called by its colour has no name of its own.
    init(of boulder: SectionBoulderDetail, usesFont: Bool) {
        isNew = false
        color = boulder.holdColor
        grade = SetterGradeChoice(opened: boulder.grade)
        grade.usesFont = usesFont
        setOn = boulder.setOn
        name = boulder.holdColor.map(SectionColor.name) == boulder.name ? "" : boulder.name
        rule = boulder.rule ?? ""
        tags = Set(boulder.tags?.gym ?? [])
    }

    /// All that a new boulder needs; an old one may have no grade.
    var isComplete: Bool {
        color != nil && (!isNew || grade.grade != nil)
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

    mutating func pick(grade label: String) {
        grade.label = label
        gradeWasPicked = true
    }

    /// Shows the other scale. That alone changes no grade.
    mutating func show(font: Bool) {
        grade.usesFont = font
    }

    /// Empties the form for the next boulder of the same set: the day, the scale and who fills it in stay.
    mutating func next() {
        let kept = tagger
        self = SectionBoulderForm(usesFont: grade.usesFont, setOn: setOn)
        tagger = kept
    }

    /// Nil without a colour. The grade of a boulder that is changed goes along only when it was picked here.
    func input(requestId: UUID? = nil) -> SectionBoulderInput? {
        let word = tagger == .gym && tagsWereTouched ? SectionStyleChoice(tags) : nil
        return color.map {
            SectionBoulderInput(
                clientRequestId: requestId, grade: isNew || gradeWasPicked ? grade.grade : nil, holdColor: $0,
                name: Self.trimmed(name), setOn: setOn, rule: Self.trimmed(rule), styles: word?.styles,
                holdTypes: word?.holdTypes)
        }
    }

    private static func trimmed(_ text: String) -> String? {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? nil : text
    }
}
