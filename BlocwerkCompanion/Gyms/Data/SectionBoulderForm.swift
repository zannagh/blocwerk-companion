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
    }

    /// All that a new boulder needs; an old one may have no grade.
    var isComplete: Bool {
        color != nil && (!isNew || grade.grade != nil)
    }

    var hasNameOrRule: Bool {
        !name.isEmpty || !rule.isEmpty
    }

    mutating func pick(grade label: String) {
        grade.label = label
        gradeWasPicked = true
    }

    /// Shows the other scale. That alone changes no grade.
    mutating func show(font: Bool) {
        grade.usesFont = font
    }

    /// Empties the form for the next boulder of the same set: the day and the scale stay.
    mutating func next() {
        self = SectionBoulderForm(usesFont: grade.usesFont, setOn: setOn)
    }

    /// Nil without a colour. The grade of a boulder that is changed goes along only when it was picked here.
    func input(requestId: UUID? = nil) -> SectionBoulderInput? {
        color.map {
            SectionBoulderInput(
                clientRequestId: requestId, grade: isNew || gradeWasPicked ? grade.grade : nil, holdColor: $0,
                name: Self.trimmed(name), setOn: setOn, rule: Self.trimmed(rule))
        }
    }

    private static func trimmed(_ text: String) -> String? {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? nil : text
    }
}
