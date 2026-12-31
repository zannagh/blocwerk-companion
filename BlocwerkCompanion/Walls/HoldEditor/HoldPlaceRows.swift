import SwiftUI

/// Which hold of the product's set the picked hold is, and how it is mounted, as the website asks it. A product that
/// takes only one way is not asked.
struct HoldPlaceRows: View {
    static let ways = [("Screw", "Screws (Spax)"), ("Bolt", "Bolt")]

    let hold: EditedHold
    let product: HoldProduct
    let model: HoldEditorModel

    var body: some View {
        if let set = product.set, !set.isEmpty {
            which(set)
        }
        mounting
    }

    private func which(_ set: [HoldProductSetHold]) -> some View {
        let taken = Self.taken(hold, in: model.holds)
        return HStack {
            Text("Which one").bwFont(.secondary).foregroundStyle(.bwText)
            Spacer()
            WrappingMenu(name: "Which one of the set", value: set.first { $0.id == hold.setMemberId }?.name ?? "Not set") {
                Picker("Which one of the set", selection: selection) {
                    Text("Not set").tag(UUID?.none)
                    ForEach(set) { member in
                        Text(taken.contains(member.id) ? "\(member.name) ✓" : member.name)
                            .accessibilityLabel(
                                taken.contains(member.id) ? "\(member.name), already on this photo" : member.name)
                            .tag(UUID?.some(member.id))
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var mounting: some View {
        if let only = product.mounts, only.count == 1, let label = Self.ways.first(where: { $0.0 == only[0] })?.1 {
            Text("Mounted with: \(label) (this product takes only that)")
                .bwFont(.small).foregroundStyle(.bwTextSecondary)
        } else {
            VStack(alignment: .leading, spacing: BWSpace.xs) {
                Text("Mounted with").bwFont(.secondary).foregroundStyle(.bwText)
                ForEach(Self.ways, id: \.0) { way, label in
                    Toggle(label, isOn: toggle(way)).bwFont(.secondary).frame(minHeight: 44)
                }
            }
        }
    }

    private var selection: Binding<UUID?> {
        Binding(get: { hold.setMemberId }, set: { member in model.change(hold.id) { $0.setMemberId = member } })
    }

    private func toggle(_ way: String) -> Binding<Bool> {
        Binding(
            get: { hold.mount?.contains(way) == true },
            set: { isOn in model.change(hold.id) { $0.mount = Self.mount($0.mount, way, isOn: isOn) } })
    }

    /// The ways in their order; none at all is nothing said.
    static func mount(_ mount: [String]?, _ way: String, isOn: Bool) -> [String]? {
        let kept = ways.map(\.0).filter { $0 == way ? isOn : mount?.contains($0) == true }
        return kept.isEmpty ? nil : kept
    }

    /// The holds of the set that other holds of this photo are.
    static func taken(_ hold: EditedHold, in holds: [EditedHold]) -> Set<UUID> {
        Set(holds.filter { $0.id != hold.id && $0.productId == hold.productId }.compactMap(\.setMemberId))
    }
}
