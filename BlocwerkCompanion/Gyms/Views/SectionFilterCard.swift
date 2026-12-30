import SwiftUI

/// The filter of a section's boulders. It offers only what stands there.
struct SectionFilterCard: View {
    let boulders: [SectionBoulder]
    @Binding var filter: SectionFilter

    @Environment(\.prefersFontGrades) private var prefersFont
    @Environment(\.seesGymLevels) private var seesLevels

    var body: some View {
        let colors = SectionFilter.colors(of: boulders)
        let grades = SectionFilter.grades(of: boulders, usesFont: prefersFont, seesLevels: seesLevels)
        let tags = SectionFilter.tags(of: boulders)
        let names = LevelFilter.names(LevelFilter.there(boulders.map(\.level)))
        if colors.count > 1 || grades.count > 1 || !tags.isEmpty {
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
                            gradeLabel(names)
                            Spacer(minLength: 0)
                            bound("Easiest", $filter.from, grades, names)
                            Text("–").foregroundStyle(.bwTextSecondary)
                            bound("Hardest", $filter.to, grades, names)
                        }
                        VStack(alignment: .leading, spacing: BWSpace.xs) {
                            gradeLabel(names)
                            bound("Easiest", $filter.from, grades, names)
                            bound("Hardest", $filter.to, grades, names)
                        }
                    }
                }
                SectionTagPicker(tags: tags, value: $filter.like)
            }
            .bwCard(padding: BWSpace.xl)
            // The bounds are labels of the scale they were picked in.
            .onChange(of: prefersFont) { (filter.from, filter.to) = (LevelFilter.kept(filter.from), LevelFilter.kept(filter.to)) }
        }
    }

    private func gradeLabel(_ names: [String: String]) -> some View {
        Text(names.isEmpty ? "Grade" : "Level").bwFont(.small).foregroundStyle(.bwTextSecondary)
    }

    private func color(_ key: String) -> some View {
        let isPicked = filter.color == key
        return HoldColorButton(color: key, isPicked: isPicked) { filter.color = isPicked ? nil : key }
    }

    private func bound(
        _ title: String, _ value: Binding<String?>, _ grades: [String], _ names: [String: String]
    ) -> some View {
        let what = names.isEmpty ? "grade" : "level"
        return Picker("\(title) \(what)", selection: value) {
            Text(title).tag(String?.none)
            ForEach(grades, id: \.self) { Text(names[$0] ?? $0).tag(String?.some($0)) }
        }
        .pickerStyle(.menu)
        .labelsHidden()
        .fixedSize()
        .accessibilityLabel("\(title) \(what)")
    }
}
