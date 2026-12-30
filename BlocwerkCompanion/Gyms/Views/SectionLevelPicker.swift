import SwiftUI

/// The level of a boulder in a gym with its own grades: the names to tap, the range of the picked one, and for whoever
/// runs the gym the grade within it, folded away.
struct SectionLevelPicker: View {
    @Binding var form: SectionBoulderForm
    let levels: [GradeLevel]
    /// Off for a climber: how hard a boulder is within its level is the gym's to say.
    let exactIsOpen: Bool

    @State private var showsExact = false

    private var picked: GradeLevel? {
        levels.first { $0.id == form.levelId }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.l) {
            Text("Level")
                .bwFont(.button)
                .foregroundStyle(.bwTextHeading)
                .accessibilityAddTraits(.isHeader)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 72), spacing: BWSpace.m)], spacing: BWSpace.m) {
                ForEach(levels) { level in
                    GradeButton(title: level.name, isPicked: level.id == form.levelId) { form.pick(level: level.id) }
                }
            }
            if let picked {
                Text("Level \(picked.name): \(GradeLevel.range(from: picked.from, to: picked.to, usesFont: form.grade.usesFont))")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
                if exactIsOpen {
                    exact
                }
            }
        }
        .onAppear { showsExact = form.grade.grade != nil }
    }

    private var exact: some View {
        DisclosureGroup(isExpanded: $showsExact) {
            VStack(alignment: .leading, spacing: BWSpace.l) {
                Picker("Grade scale", selection: Binding(get: { form.grade.usesFont }, set: { form.show(font: $0) })) {
                    Text("Font").tag(true)
                    Text("V").tag(false)
                }
                .pickerStyle(.segmented)
                .frame(width: 104)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 54), spacing: BWSpace.m)], spacing: BWSpace.m) {
                    ForEach(form.grade.usesFont ? GradeScale.fontGrades : GradeScale.vGrades, id: \.self) { grade in
                        let isPicked = grade == form.grade.label
                        // Tapped again it is taken off: not sure.
                        GradeButton(title: grade, isPicked: isPicked) { form.pick(grade: isPicked ? nil : grade) }
                    }
                }
            }
            .padding(.top, BWSpace.m)
        } label: {
            Text("More exact, if you know")
                .bwFont(.button)
                .foregroundStyle(.bwTextHeading)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        }
        .tint(.bwTextSecondary)
    }
}
