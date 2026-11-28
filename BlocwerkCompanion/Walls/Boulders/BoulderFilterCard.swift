import SwiftUI

/// The wall view's filter card, as on the web: a collapsed "Filters" chip with a count, then search, sort, grade
/// range and, for a signed-in reader, their own filters. It only narrows the list.
struct BoulderFilterCard: View {
    @Binding var filter: BoulderFilter
    let showsMine: Bool

    @State private var isOpen = false

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.xl) {
            Button { withAnimation(.easeOut(duration: 0.18)) { isOpen.toggle() } } label: { summary }
                .buttonStyle(.plain)
                .accessibilityValue(isOpen ? "Expanded" : "Collapsed")
            if isOpen {
                BWInputField(title: "Search name, grade, setter", text: $filter.search)
                    .accessibilityLabel("Search boulders")
                sortRow
                GradeRangePicker(min: $filter.gradeMin, max: $filter.gradeMax)
                if showsMine {
                    Toggle("Attempted by me", isOn: $filter.attempted)
                    Toggle("Done by me", isOn: $filter.done)
                    Toggle("Not done by me", isOn: $filter.notDone)
                    Toggle("My favourites", isOn: $filter.favourites)
                }
            }
        }
        .toggleStyle(.switch)
        .bwFont(.secondary)
        .foregroundStyle(.bwText)
        .bwCard(padding: BWSpace.xl)
    }

    private var summary: some View {
        HStack(spacing: BWSpace.m) {
            Image(systemName: "line.3.horizontal.decrease")
            Text("Filters").bwFont(.button)
            if filter.activeCount > 0 {
                Text("\(filter.activeCount)")
                    .bwFont(.chip)
                    .foregroundStyle(.bwOnAccent)
                    .padding(.horizontal, BWSpace.s)
                    .background(.bwAccent, in: .capsule)
            }
            Spacer()
            Image(systemName: "chevron.down").rotationEffect(.degrees(isOpen ? 180 : 0))
        }
        .foregroundStyle(.bwTextHeading)
        .contentShape(.rect)
    }

    private var sortRow: some View {
        HStack {
            Text("Sort").bwFont(.small).foregroundStyle(.bwTextSecondary)
            Spacer()
            Picker("Sort", selection: $filter.sort) {
                ForEach(BoulderSort.allCases.filter { showsMine || $0 != .myAttempts }) { sort in
                    Text(sort.title).tag(sort)
                }
            }
            .pickerStyle(.menu)
        }
    }
}
