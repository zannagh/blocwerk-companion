import SwiftUI

/// The fields of a boulder of a section: colour and grade to tap, the day, its place on the map, and the name and rule
/// folded away.
struct SectionBoulderFields: View {
    @Binding private var form: SectionBoulderForm
    /// Off for whoever may change a boulder but not its grade.
    private let gradeIsOpen: Bool
    /// Whoever fills this in set the boulder.
    private let dayIsKnown: Bool
    /// The map its place is tapped on; nil where the instance takes none.
    private let spot: SectionSpotModel?
    /// What was added since that map was read.
    private let added: [SectionBoulder]

    @State private var showsMore: Bool

    init(
        form: Binding<SectionBoulderForm>, gradeIsOpen: Bool = true, dayIsKnown: Bool = false, spot: SectionSpotModel? = nil,
        added: [SectionBoulder] = []
    ) {
        _form = form
        self.gradeIsOpen = gradeIsOpen
        self.dayIsKnown = dayIsKnown
        self.spot = spot
        self.added = added
        _showsMore = State(initialValue: form.wrappedValue.hasNameOrRule)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.xxl) {
            colors
            if gradeIsOpen, let levels = form.levels {
                // A climber who adds one picks the level alone: how hard within it is the gym's to say.
                SectionLevelPicker(form: $form, levels: levels, exactIsOpen: !form.isNewBoulder || dayIsKnown)
            } else if gradeIsOpen {
                grades
            } else {
                Text("The gym's team decides the grade. You can vote on it once you logged the boulder.")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
            }
            day
            if let spot {
                SectionBoulderSpot(form: $form, model: spot, added: added)
            }
            if form.tagger != nil {
                SectionTagsField(form: $form)
            }
            more
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .bwCard(padding: BWSpace.xxl)
    }

    private var colors: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            title("Colour of the holds" + (form.color.map { ": \(SectionColor.name($0))" } ?? ""))
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 44), spacing: 0)], alignment: .leading, spacing: 0) {
                ForEach(SectionColor.keys, id: \.self) { key in
                    HoldColorButton(color: key, isPicked: form.color == key) { form.color = key }
                }
            }
        }
    }

    private var grades: some View {
        VStack(alignment: .leading, spacing: BWSpace.l) {
            HStack(spacing: BWSpace.l) {
                title("Grade")
                Spacer(minLength: 0)
                Picker("Grade scale", selection: Binding(get: { form.grade.usesFont }, set: { form.show(font: $0) })) {
                    Text("Font").tag(true)
                    Text("V").tag(false)
                }
                .pickerStyle(.segmented)
                .frame(width: 104)
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 54), spacing: BWSpace.m)], spacing: BWSpace.m) {
                ForEach(form.grade.usesFont ? GradeScale.fontGrades : GradeScale.vGrades, id: \.self) { grade in
                    GradeButton(title: grade, isPicked: grade == form.grade.label) { form.pick(grade: grade) }
                }
            }
        }
    }

    /// Days are the server's, without a time zone, so the picker works in UTC.
    private var day: some View {
        let today = CalendarDay.today()
        return VStack(alignment: .leading, spacing: BWSpace.m) {
            Toggle(dayIsKnown ? "Set on a day" : "Set on a day, if you know", isOn: Binding(
                get: { form.setOn != nil }, set: { form.setOn = $0 ? today : nil }))
                .toggleStyle(.switch)
            if let setOn = form.setOn {
                DatePicker(
                    "Set on",
                    selection: Binding(get: { setOn.date }, set: { form.setOn = .today(now: $0) }),
                    in: ...max(today, setOn).date, displayedComponents: .date)
                    .environment(\.timeZone, .gmt)
                    // The switch above says it; with large text the label would be left out and leave a hole.
                    .labelsHidden()
            }
        }
        .bwFont(.secondary)
        .foregroundStyle(.bwText)
    }

    private var more: some View {
        DisclosureGroup(isExpanded: $showsMore) {
            VStack(alignment: .leading, spacing: BWSpace.m) {
                label("Name")
                BWInputField(title: "Without one it is called by its colour", text: $form.name)
                    .accessibilityLabel("Name")
                label("Rule")
                BWInputField(title: "e.g. no arete", text: $form.rule)
                    .accessibilityLabel("Rule")
            }
            .padding(.top, BWSpace.m)
        } label: {
            Text("Name and rule")
                .bwFont(.button)
                .foregroundStyle(.bwTextHeading)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        }
        .tint(.bwTextSecondary)
    }

    private func title(_ text: String) -> some View {
        Text(text).bwFont(.button).foregroundStyle(.bwTextHeading).accessibilityAddTraits(.isHeader)
    }

    /// Read out by the field itself.
    private func label(_ text: String) -> some View {
        Text(text).bwFont(.small).foregroundStyle(.bwTextSecondary).accessibilityHidden(true)
    }
}
