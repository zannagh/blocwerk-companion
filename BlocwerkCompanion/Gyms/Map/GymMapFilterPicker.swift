import SwiftUI

/// The filter's pickers. They offer only what hangs in the gym.
struct GymMapFilterPicker: View {
    let model: GymMapModel
    /// The picking is done.
    let done: () -> Void

    var body: some View {
        let grades = model.grades
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 52), spacing: 0)], alignment: .leading, spacing: 0) {
            ForEach(model.colors, id: \.self) { key in
                HoldColorButton(color: key, isPicked: model.filter.colors.contains(key)) {
                    change { $0.toggle(key) }
                }
            }
        }
        if !grades.isEmpty {
            // One under the other where the two do not fit beside each other.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: BWSpace.m) { bounds(grades) }
                VStack(alignment: .leading, spacing: BWSpace.m) { bounds(grades) }
            }
        }
        SectionTagPicker(
            tags: model.tags,
            value: Binding(get: { model.filter.like }, set: { like in change { $0.like = like } }), isBoxed: true)
        HStack(spacing: BWSpace.m) {
            Button("Clear") { model.narrow(GymMapFilter()) }
                .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
                .disabled(!model.filter.isSet)
            Button("Show \(SectionSet.count(model.matching).lowercased())", action: done)
                .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
        }
    }

    @ViewBuilder
    private func bounds(_ grades: [String]) -> some View {
        bound("Easiest", model.filter.from, grades) { grade in change { $0.setEasiest(grade, in: grades) } }
        bound("Hardest", model.filter.to, grades) { grade in change { $0.setHardest(grade, in: grades) } }
    }

    private func bound(_ title: String, _ value: String?, _ grades: [String], set: @escaping (String?) -> Void) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.xxs) {
            Text(title).bwFont(.small).foregroundStyle(.bwTextSecondary)
            Picker(title, selection: Binding(get: { value }, set: set)) {
                Text("Any").tag(String?.none)
                let names = LevelFilter.names(model.levels)
                ForEach(grades, id: \.self) { Text(names[$0] ?? $0).tag(String?.some($0)) }
            }
            .pickerStyle(.menu)
            .labelsHidden()
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .overlay { RoundedRectangle(cornerRadius: BWRadius.md).strokeBorder(.bwBorder) }
        }
    }

    private func change(_ edit: (inout GymMapFilter) -> Void) {
        var filter = model.filter
        edit(&filter)
        model.narrow(filter)
    }
}
