import UIKit

/// "Changes": what the last wall update did to the holds.
extension EditorHighlight {
    static func changes(_ holds: [EditedHold], takenBack: Set<UUID> = []) -> EditorHighlight {
        EditorHighlight(
            key: .changes, name: "Changes", about: "What the last wall update found",
            nothing: "The last update left nothing to look at", word: "changed",
            chips: PanelHoldChange.Kind.allCases.map { chip($0, holds, takenBack) })
    }

    private static func chip(_ kind: PanelHoldChange.Kind, _ holds: [EditedHold], _ takenBack: Set<UUID>) -> HighlightChip {
        let (key, name, look) = facts(kind)
        // Under "Changed" the line says that it is marked: not of a mark that is taken back.
        let lines = holds.compactMap { hold in
            hold.change.flatMap { change in
                let text = kind == .changed && takenBack.contains(hold.id) ? "Mark taken back" : change.text
                return change.kind == kind ? (hold.id, text) : nil
            }
        }
        return HighlightChip(
            key: key, name: name, word: name.lowercased(), look: look, lines: Dictionary(lines) { first, _ in first })
    }

    private static func facts(_ kind: PanelHoldChange.Kind) -> (String, String, HighlightLook) {
        switch kind {
        case .new:
            ("new", "New", HighlightLook(color: rgb(0x4B, 0xE3, 0x94), dash: [], sign: .plus))
        case .moved:
            ("moved", "Moved", HighlightLook(color: rgb(0x7C, 0xBC, 0xFF), dash: [7, 3], sign: .arrow))
        case .changed:
            ("changed", "Changed", HighlightLook(color: rgb(0xFF, 0xC9, 0x4D), dash: [2, 3], sign: .wave))
        case .notFound:
            ("lost", "Not found", HighlightLook(color: .white, dash: [2, 4], sign: .question))
        }
    }

    static func rgb(_ red: CGFloat, _ green: CGFloat, _ blue: CGFloat) -> UIColor {
        UIColor(red: red / 255, green: green / 255, blue: blue / 255, alpha: 1)
    }
}
