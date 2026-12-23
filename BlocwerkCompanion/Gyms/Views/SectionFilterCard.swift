import SwiftUI

/// The filter of a section's boulders. It offers only what stands there.
struct SectionFilterCard: View {
    let boulders: [SectionBoulder]
    @Binding var filter: SectionFilter

    @Environment(\.prefersFontGrades) private var prefersFont

    var body: some View {
        let colors = SectionFilter.colors(of: boulders)
        let grades = SectionFilter.grades(of: boulders, usesFont: prefersFont)
        if colors.count > 1 || grades.count > 1 {
            VStack(alignment: .leading, spacing: BWSpace.m) {
                if colors.count > 1 {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 44), spacing: 0)], alignment: .leading, spacing: 0) {
                        ForEach(colors, id: \.self) { key in color(key) }
                    }
                }
                if grades.count > 1 {
                    // One under the other where the two do not fit beside each other.
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: BWSpace.m) {
                            gradeLabel
                            Spacer(minLength: 0)
                            bound("Easiest", $filter.from, grades)
                            Text("–").foregroundStyle(.bwTextSecondary)
                            bound("Hardest", $filter.to, grades)
                        }
                        VStack(alignment: .leading, spacing: BWSpace.xs) {
                            gradeLabel
                            bound("Easiest", $filter.from, grades)
                            bound("Hardest", $filter.to, grades)
                        }
                    }
                }
            }
            .bwCard(padding: BWSpace.xl)
            // The bounds are labels of the scale they were picked in.
            .onChange(of: prefersFont) { (filter.from, filter.to) = (nil, nil) }
        }
    }

    private var gradeLabel: some View {
        Text("Grade").bwFont(.small).foregroundStyle(.bwTextSecondary)
    }

    private func color(_ key: String) -> some View {
        let isPicked = filter.color == key
        return Button { filter.color = isPicked ? nil : key } label: {
            HoldColorDot(color: key, size: 26)
                .padding(BWSpace.xs)
                .overlay { Circle().strokeBorder(isPicked ? Color.bwAccent : .clear, lineWidth: 2.5) }
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(SectionColor.name(key))
        .accessibilityAddTraits(isPicked ? .isSelected : [])
    }

    private func bound(_ title: String, _ value: Binding<String?>, _ grades: [String]) -> some View {
        Picker("\(title) grade", selection: value) {
            Text(title).tag(String?.none)
            ForEach(grades, id: \.self) { Text($0).tag(String?.some($0)) }
        }
        .pickerStyle(.menu)
        .labelsHidden()
        .fixedSize()
        .accessibilityLabel("\(title) grade")
    }
}
