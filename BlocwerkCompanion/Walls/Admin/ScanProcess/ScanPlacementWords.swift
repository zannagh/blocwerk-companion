import Foundation

/// The words for a placement report's codes, as the web says them. An unknown code is shown as it is: the lists are open.
enum ScanPlacementWords {
    static let maxTips = 3

    private static let warnings = [
        "few-holds-found": "few of the wall's holds were found again",
        "holds-in-one-line": "the holds found again lie close to one line",
        "size-unpinned": "no two opposite faces of the wall confirm its size",
        "size-unconfirmed": "the scan's size differs from the stored model and nothing confirms it",
        "left-out-high": "the holds left out of the fit land far from their stored places",
        "main-plane-off": "the main wall's plane does not sit on the scanned surface",
    ]

    private static let tips = [
        "film-closer": "Film closer, 1–1.5 m from the wall, so the holds stand out.",
        "cover-whole-wall": "Cover the whole wall, left to right and top to bottom.",
        "film-wall-ends": "Film both ends of the wall and the walls beside it.",
        "move-slowly": "Move slowly, in steady light, with no one climbing.",
        "floor-in-view": "Start with the floor and kickboard in view.",
    ]

    /// The warnings as one sentence, or nil when there are none.
    static func warningLine(_ report: ScanPlacementReport?) -> String? {
        guard let list = report?.warnings, !list.isEmpty else {
            return nil
        }
        return "Warnings: " + list.map { warnings[$0] ?? $0 }.joined(separator: "; ") + "."
    }

    /// Up to `maxTips` tips for a better scan, each once.
    static func tipLines(_ report: ScanPlacementReport?) -> [String] {
        var seen = Set<String>()
        return (report?.tips ?? []).map { tips[$0] ?? $0 }.filter { seen.insert($0).inserted }.prefix(maxTips).map(\.self)
    }
}
