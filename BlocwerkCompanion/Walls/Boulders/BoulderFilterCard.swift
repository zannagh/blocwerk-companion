import SwiftUI

/// The wall view's list head, as on the web: a square search chip just before the "Filters" chip with its count;
/// the search field takes a row of its own under them while open, and the filter panel (sort, grade range and, for a
/// signed-in reader, their own filters) opens below. It only narrows the list.
struct BoulderFilterCard: View {
    @Binding var filter: BoulderFilter
    let showsMine: Bool
    /// The instance answered `boulder-meta`: "Created by me", "Has beta video" and "Needs review" can be offered.
    var showsMeta = false

    @State private var isOpen = false
    @State private var isSearching = false
    @FocusState private var searchFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            HStack(spacing: BWSpace.m) {
                searchChip
                Button { withAnimation(.easeOut(duration: 0.18)) { isOpen.toggle() } } label: { summary }
                    .buttonStyle(.plain)
                    .accessibilityValue(isOpen ? "Expanded" : "Collapsed")
            }
            .fixedSize(horizontal: false, vertical: true)
            if isSearching || !filter.search.isEmpty {
                searchRow
            }
            if isOpen {
                panel
            }
        }
    }

    private var searchChip: some View {
        let isActive = isSearching || !filter.search.isEmpty
        return Button {
            withAnimation(.easeOut(duration: 0.15)) { isSearching = true }
            searchFocused = true
        } label: {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(isActive ? Color.bwAccent : .bwTextSecondary)
                .frame(width: 44)
                .frame(maxHeight: .infinity)
                .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.lg))
                .overlay { RoundedRectangle(cornerRadius: BWRadius.lg).strokeBorder(isActive ? Color.bwAccent : .bwBorderLight) }
                .bwShadow(.sm)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Search boulders")
    }

    private var searchRow: some View {
        HStack(spacing: BWSpace.m) {
            BWInputField(title: "Search name, grade, setter", text: $filter.search)
                .focused($searchFocused)
                .accessibilityLabel("Search boulders")
            Button("Close search", systemImage: "xmark") {
                filter.search = ""
                searchFocused = false
                withAnimation(.easeOut(duration: 0.15)) { isSearching = false }
            }
            .buttonStyle(.bwIcon)
        }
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
                    .background(.bwAccentFill, in: .capsule)
            }
            Spacer()
            Image(systemName: "chevron.down").rotationEffect(.degrees(isOpen ? 180 : 0))
        }
        .foregroundStyle(.bwTextHeading)
        .contentShape(.rect)
        .bwCard(padding: BWSpace.xl)
    }

    private var panel: some View {
        VStack(alignment: .leading, spacing: BWSpace.xl) {
            sortRow
            GradeRangePicker(min: $filter.gradeMin, max: $filter.gradeMax)
            if showsMine {
                Toggle("Attempted by me", isOn: $filter.attempted)
                Toggle("Done by me", isOn: $filter.done)
                Toggle("Not done by me", isOn: $filter.notDone)
                Toggle("My favourites", isOn: $filter.favourites)
            }
            if showsMeta {
                Toggle("Created by me", isOn: $filter.createdByMe)
                Toggle("Has beta video", isOn: $filter.hasBetaVideo)
                Toggle("Needs review", isOn: $filter.needsReview)
            }
        }
        .toggleStyle(.switch)
        .bwFont(.secondary)
        .foregroundStyle(.bwText)
        .bwCard(padding: BWSpace.xl)
    }

    private var sortRow: some View {
        ViewThatFits(in: .horizontal) {
            HStack {
                sortTitle
                Spacer()
                sortPicker.pickerStyle(.menu).fixedSize()
            }
            // The largest text sizes.
            VStack(alignment: .leading, spacing: BWSpace.xs) {
                sortTitle
                sortPicker.pickerStyle(.menu).fixedSize()
            }
            VStack(alignment: .leading, spacing: BWSpace.xs) {
                sortTitle
                sortMenu
            }
        }
    }

    /// For an order too long for one line: a menu picker breaks its words anywhere and runs into the row below.
    private var sortMenu: some View {
        Menu {
            sortPicker.pickerStyle(.inline)
        } label: {
            HStack {
                Text(filter.sort.title).multilineTextAlignment(.leading)
                Image(systemName: "chevron.up.chevron.down").imageScale(.small)
            }
            .foregroundStyle(.bwAccent)
        }
        .accessibilityLabel("Sort")
        .accessibilityValue(filter.sort.title)
    }

    private var sortTitle: some View {
        Text("Sort").bwFont(.small).foregroundStyle(.bwTextSecondary)
    }

    private var sortPicker: some View {
        Picker("Sort", selection: $filter.sort) {
            ForEach(BoulderSort.allCases.filter { showsMine || $0 != .myAttempts }) { sort in
                Text(sort.title).tag(sort)
            }
        }
    }
}
