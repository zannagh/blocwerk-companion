import SwiftUI

/// "Proposed Grade", as the web's grade picker: V Scale or Font, then the grade or "No grade". Switching the scale
/// changes only what is shown, never the grade; it opens on the scale the grade is written in.
struct SetterGradePicker: View {
    @Binding var grade: String?

    @Environment(InstanceStore.self) private var instances
    @State private var choice: SetterGradeChoice
    @State private var hasAppeared = false

    init(grade: Binding<String?>) {
        _grade = grade
        _choice = State(initialValue: SetterGradeChoice(opened: grade.wrappedValue))
    }

    var body: some View {
        HStack(spacing: BWSpace.l) {
            Picker("Scale", selection: held(\.usesFont)) {
                Text("V Scale").tag(false)
                Text("Font").tag(true)
            }
            .pickerStyle(.segmented)
            .frame(width: 150)
            Spacer(minLength: 0)
            Picker("Grade", selection: held(\.label)) {
                Text("No grade").tag(String?.none)
                ForEach(choice.usesFont ? GradeScale.fontGrades : GradeScale.vGrades, id: \.self) { value in
                    Text(value).tag(String?.some(value))
                }
            }
            .pickerStyle(.menu)
            .accessibilityLabel("Proposed grade")
        }
        .onAppear {
            // Once: scrolled out and back in, the picker keeps the scale it was switched to.
            guard !hasAppeared else {
                return
            }
            hasAppeared = true
            if grade == nil, let client = instances.client {
                // No grade yet: the scale the account prefers, as on the web.
                choice.usesFont = GradeScalePreference.prefersFont(instance: WallCaches.partition(for: client.baseURL))
            }
        }
    }

    /// Every tap goes through `choice`, which alone says what the grade is then.
    private func held<Value>(_ part: WritableKeyPath<SetterGradeChoice, Value>) -> Binding<Value> {
        Binding {
            choice[keyPath: part]
        } set: { value in
            choice[keyPath: part] = value
            grade = choice.grade
        }
    }
}
