import SwiftUI

/// The easiest and hardest grade shown, on the V or the Font scale; switching the scale converts the bounds.
struct GradeRangePicker: View {
    @Binding var min: String?
    @Binding var max: String?

    @State private var usesFont = false

    var body: some View {
        HStack(spacing: BWSpace.m) {
            Text("Grade").bwFont(.small).foregroundStyle(.bwTextSecondary)
            Picker("Scale", selection: scale) {
                Text("V").tag(false)
                Text("Font").tag(true)
            }
            .pickerStyle(.segmented)
            .frame(width: 104)
            Spacer(minLength: 0)
            bound("Min", $min, label: "Easiest grade")
            Text("–").foregroundStyle(.bwTextSecondary)
            bound("Max", $max, label: "Hardest grade")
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
            let convert: (String?) -> String? = { grade in
                grade.map { (toFont ? GradeScale.toFont($0) : GradeScale.toV($0)) ?? $0 }
            }
            min = convert(min)
            max = convert(max)
        }
    }

    private func bound(_ title: String, _ value: Binding<String?>, label: String) -> some View {
        Picker(title, selection: value) {
            Text(title).tag(String?.none)
            ForEach(usesFont ? GradeScale.fontGrades : GradeScale.vGrades, id: \.self) { grade in
                Text(grade).tag(String?.some(grade))
            }
        }
        .pickerStyle(.menu)
        .labelsHidden()
        .accessibilityLabel(label)
    }
}
