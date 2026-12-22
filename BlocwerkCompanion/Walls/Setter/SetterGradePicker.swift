import SwiftUI

/// "Proposed Grade", as the web's grade picker: V Scale or Font, then the grade or "No grade". Switching the scale
/// changes only what is shown, never the grade; it opens on the scale the grade is written in.
struct SetterGradePicker: View {
    @Binding var grade: String?

    @Environment(InstanceStore.self) private var instances
    @State private var usesFont = true
    @State private var choice = SetterGradeChoice()
    @State private var hasOpened = false

    var body: some View {
        HStack(spacing: BWSpace.l) {
            Picker("Scale", selection: $usesFont) {
                Text("V Scale").tag(false)
                Text("Font").tag(true)
            }
            .pickerStyle(.segmented)
            .frame(width: 150)
            Spacer(minLength: 0)
            Picker("Grade", selection: shown) {
                Text("No grade").tag(String?.none)
                ForEach(usesFont ? GradeScale.fontGrades : GradeScale.vGrades, id: \.self) { value in
                    Text(value).tag(String?.some(value))
                }
            }
            .pickerStyle(.menu)
            .accessibilityLabel("Proposed grade")
        }
        .onAppear {
            // Once: scrolled out and back in, the picker keeps its scale and the grade it opened with.
            guard !hasOpened else {
                return
            }
            hasOpened = true
            choice.opened = grade
            if let grade {
                usesFont = GradeScale.fontGrades.contains(grade) || !GradeScale.vGrades.contains(grade)
            } else if let client = instances.client {
                // No grade yet: the scale the account prefers, as on the web.
                usesFont = GradeScalePreference.prefersFont(instance: WallCaches.partition(for: client.baseURL))
            }
        }
    }

    private var shown: Binding<String?> {
        Binding {
            choice.label(grade, font: usesFont)
        } set: { label in
            grade = choice.picking(label, over: grade, font: usesFont)
        }
    }
}
