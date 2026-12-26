import SwiftUI

/// "Boulders": those that hung in the gym on the session's day, by section, to tick off.
struct PastBoulderPicker: View {
    let model: PastBouldersModel

    @State private var open: UUID?

    var body: some View {
        switch model.state {
        case .nothing:
            EmptyView()
        case .reading:
            BWLoadingText()
        case .failed:
            BWNotice(text: "The boulders could not be read. You can still save the session without them.", kind: .danger)
            Button("Try again") { Task { await model.readAgain() } }
                .buttonStyle(BWSecondaryButtonStyle())
        case .read(let day) where day.sections.isEmpty:
            Text("No boulders are known for that day. You can add climbs by grade next.")
                .bwFont(.secondary)
                .foregroundStyle(.bwTextSecondary)
        case .read(let day):
            sections(of: day)
        }
    }

    private func sections(of day: GymDay) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Text("Boulders")
                .bwFont(.sectionTitle)
                .foregroundStyle(.bwTextHeading)
                .accessibilityAddTraits(.isHeader)
            ForEach(day.sections) { section in
                row(section)
                if open == section.id {
                    PastSectionContent(model: model, section: section)
                }
            }
            Text(Self.count(model.picks.count))
                .bwFont(.secondary)
                .foregroundStyle(.bwTextSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .onChange(of: model.picks.count) { _, count in
            AccessibilityNotification.Announcement(Self.count(count)).post()
        }
    }

    private func row(_ section: GymDaySection) -> some View {
        let picked = section.boulders.count { model.picks.type(of: $0.id) != nil }
        let isOpen = open == section.id
        return Button {
            open = isOpen ? nil : section.id
        } label: {
            PlaceRow(
                symbol: "square.grid.2x2", name: section.name, detail: picked > 0 ? "\(picked) picked" : nil,
                trailing: isOpen ? "chevron.down" : "chevron.right")
        }
        .buttonStyle(.plain)
        .accessibilityValue(isOpen ? "Expanded" : "Collapsed")
    }

    static func count(_ picked: Int) -> String {
        picked == 0 ? "No boulders picked" : "\(boulders(picked)) picked"
    }

    static func boulders(_ count: Int) -> String {
        count == 1 ? "1 boulder" : "\(count) boulders"
    }
}
