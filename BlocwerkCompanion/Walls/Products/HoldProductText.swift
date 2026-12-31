import Foundation

/// A product's mounting, set and prices in the website's words.
enum HoldProductText {
    static let ownVersion = "This wall shows its own version."

    /// "Screws or bolt", "Screws", "Bolt", or nil when nobody said.
    static func mounts(_ mounts: [String]?) -> String? {
        let screw = mounts?.contains("Screw") == true
        let bolt = mounts?.contains("Bolt") == true
        return screw && bolt ? "Screws or bolt" : screw ? "Screws" : bolt ? "Bolt" : nil
    }

    /// "Set of 12", with the holds of it that are meant: "Set of 12 · 1/12, 3/12". Nil for a single hold.
    static func set(_ set: [HoldProductSetHold]?, holds: Set<UUID>) -> String? {
        guard let set, !set.isEmpty else {
            return nil
        }
        let names = set.filter { holds.contains($0.id) }.map(\.name)
        return (["Set of \(set.count)"] + (names.isEmpty ? [] : [names.joined(separator: ", ")])).joined(separator: " · ")
    }

    /// The inventory's "9 of 12 on this wall" and, below it, "Missing: 4/12, 7/12". `unnumbered` holds of the product
    /// have no number recorded: then nothing can be called missing, and the count is only what was "recorded".
    static func onWall(_ set: [HoldProductSetHold]?, holds: Set<UUID>, unnumbered: Int = 0) -> String? {
        guard let set, !set.isEmpty else {
            return nil
        }
        let missing = set.filter { !holds.contains($0.id) }.map(\.name)
        guard missing.count < set.count else {
            return "Set of \(set.count), not recorded which ones"
        }
        let known = "\(set.count - missing.count) of \(set.count)"
        guard !missing.isEmpty else {
            return "\(known) on this wall"
        }
        return unnumbered > 0 ? "\(known) recorded" : "\(known) on this wall\nMissing: \(missing.joined(separator: ", "))"
    }

    /// "89.00 EUR · EU", with "for the whole set" where it is a set.
    static func price(_ price: HoldProductPrice, isSet: Bool) -> String {
        let amount = String(format: "%.2f", locale: Locale(identifier: "en_US_POSIX"), price.amount)
        let region = HoldPriceRegion(rawValue: price.region)?.label ?? price.region
        return "\(amount) \(price.currency)\(isSet ? " for the whole set" : "") · \(region)"
    }

    /// The price of `region` first, when there is one, and the others in the website's order.
    static func prices(
        _ prices: [HoldProductPrice]?, region: HoldPriceRegion
    ) -> (picked: HoldProductPrice?, others: [HoldProductPrice]) {
        let order = HoldPriceRegion.allCases.map(\.rawValue)
        let sorted = (prices ?? []).sorted {
            (order.firstIndex(of: $0.region) ?? order.count) < (order.firstIndex(of: $1.region) ?? order.count)
        }
        return (sorted.first { $0.region == region.rawValue }, sorted.filter { $0.region != region.rawValue })
    }
}
