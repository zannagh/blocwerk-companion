import SwiftUI

/// The easiest and hardest grade shown, on the V or the Font scale; switching the scale converts the bounds.
struct GradeRangePicker: View {
    @Binding var min: String?
    @Binding var max: String?

    /// The scale to pick from while there is no bound.
    @State private var picksFont = false

    private var usesFont: Bool {
        GradeScale.isFont(min: min, max: max) ?? picksFont
    }

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: BWSpace.m) {
                title
                scalePicker
                Spacer(minLength: 0)
                bounds
            }
            VStack(alignment: .trailing, spacing: BWSpace.m) {
                scaleRow
                bounds
            }
            // The largest text sizes.
            VStack(alignment: .trailing, spacing: BWSpace.m) {
                scaleRow
                easiest
                hardest
            }
        }
        // The scale of a bound stays when the bound is taken away.
        .onChange(of: usesFont, initial: true) { _, isFont in picksFont = isFont }
    }

    private var scaleRow: some View {
        HStack(spacing: BWSpace.m) {
            title
            Spacer(minLength: 0)
            scalePicker
        }
    }

    private var title: some View {
        Text("Grade").bwFont(.small).foregroundStyle(.bwTextSecondary).fixedSize()
    }

    private var scalePicker: some View {
        Picker("Scale", selection: scale) {
            Text("V").tag(false)
            Text("Font").tag(true)
        }
        .pickerStyle(.segmented)
        .frame(width: 104)
    }

    private var bounds: some View {
        HStack(spacing: BWSpace.m) {
            easiest
            Text("–").foregroundStyle(.bwTextSecondary)
            hardest
        }
    }

    private var easiest: some View {
        bound("Min", $min, label: "Easiest grade")
    }

    private var hardest: some View {
        bound("Max", $max, label: "Hardest grade")
    }

    private var scale: Binding<Bool> {
        Binding {
            usesFont
        } set: { toFont in
            guard toFont != usesFont else {
                return
            }
            picksFont = toFont
            let convert: (String?) -> String? = { grade in
                grade.map { (toFont ? GradeScale.toFont($0) : GradeScale.toV($0)) ?? $0 }
            }
            min = convert(min)
            max = convert(max)
        }
    }

    /// Never narrower than its words: a menu without room breaks them letter by letter.
    private func bound(_ title: String, _ value: Binding<String?>, label: String) -> some View {
        Picker(title, selection: value) {
            Text(title).tag(String?.none)
            ForEach(usesFont ? GradeScale.fontGrades : GradeScale.vGrades, id: \.self) { grade in
                Text(grade).tag(String?.some(grade))
            }
        }
        .pickerStyle(.menu)
        .labelsHidden()
        .fixedSize()
        .accessibilityLabel(label)
    }
}
