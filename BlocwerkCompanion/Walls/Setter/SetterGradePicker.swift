import SwiftUI

/// "Proposed Grade", as the web's grade picker: V Scale or Font, then the grade or "No grade". Switching the scale
/// converts the grade; it opens on the scale the grade is written in.
struct SetterGradePicker: View {
    @Binding var grade: String?

    @Environment(InstanceStore.self) private var instances
    @State private var usesFont = true

    var body: some View {
        HStack(spacing: BWSpace.l) {
            Picker("Scale", selection: scale) {
                Text("V Scale").tag(false)
                Text("Font").tag(true)
            }
            .pickerStyle(.segmented)
            .frame(width: 150)
            Spacer(minLength: 0)
            Picker("Grade", selection: $grade) {
                Text("No grade").tag(String?.none)
                ForEach(usesFont ? GradeScale.fontGrades : GradeScale.vGrades, id: \.self) { value in
                    Text(value).tag(String?.some(value))
                }
            }
            .pickerStyle(.menu)
            .accessibilityLabel("Proposed grade")
        }
        .onAppear {
            if let grade {
                usesFont = GradeScale.fontGrades.contains(grade) || !GradeScale.vGrades.contains(grade)
            } else if let client = instances.client {
                // No grade yet: the scale the account prefers, as on the web.
                usesFont = GradeScalePreference.prefersFont(instance: WallCaches.partition(for: client.baseURL))
            }
        }
    }

    private var scale: Binding<Bool> {
        Binding {
            usesFont
        } set: { toFont in
            guard toFont != usesFont else {
                return
            }
            usesFont = toFont
            if let current = grade, let converted = toFont ? GradeScale.toFont(current) : GradeScale.toV(current) {
                grade = converted
            }
        }
    }
}
