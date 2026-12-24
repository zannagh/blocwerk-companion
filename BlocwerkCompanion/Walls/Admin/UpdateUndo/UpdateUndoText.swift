import Foundation

/// The website's words around undoing the last update.
enum UpdateUndoText {
    static let ask = "Undo the last update?"
    static let stays = "Ascents, comments and videos stay with their boulders. The undone version stays in the history."

    static func about(_ offer: UpdateUndoOffer) -> String {
        "Confirmed on \(day(offer.appliedAt)), \(time(offer.appliedAt)). You can undo it until \(day(offer.until)). After the undo, "
            + "\(WallCount.text(offer.panels, "panel")) will show the photos and holds from before the update again."
    }

    /// The lists, each with its title; an empty one is left out.
    static func lists(_ offer: UpdateUndoOffer) -> [(title: String, names: [String])] {
        [
            ("Boulders that cannot come along and become historic", offer.bouldersKept),
            ("Holds edited or added since: this work does not come along", offer.holdsLeft),
            ("Boulders changed or set since: they come along, please check them", offer.bouldersEdited),
            ("Holds deleted since that come back", offer.holdsBack),
        ].filter { !$0.1.isEmpty }
    }

    static func links(_ offer: UpdateUndoOffer) -> String? {
        offer.linksLost > 0 ? "\(WallCount.text(offer.linksLost, "hold link")) made since cannot come along." : nil
    }

    static func consequence(_ offer: UpdateUndoOffer) -> String {
        guard offer.bouldersKept.count + offer.holdsLeft.count + offer.holdsBack.count + offer.linksLost > 0 else {
            return "Everything done since comes along."
        }
        return "\(WallCount.text(offer.bouldersKept.count, "boulder")) and the work on \(WallCount.text(offer.holdsLeft.count, "hold")) "
            + "listed above stay with the undone version."
            + (offer.holdsBack.isEmpty ? "" : " \(WallCount.text(offer.holdsBack.count, "deleted hold")) will be back.")
    }

    static func model(_ offer: UpdateUndoOffer) -> String? {
        switch offer.model {
        case "earlier":
            "The 3D model shows the undone version, so the earlier 3D model is shown again. Holds may need to be placed on it again."
        case "hidden":
            "The 3D model shows the undone version and no earlier one is stored, so the 3D view and the close-ups are hidden until "
                + "there is a new model."
        default: nil
        }
    }

    static func undone(_ offer: UpdateUndoOffer) -> String {
        ["The update was undone.", model(offer)].compactMap(\.self).joined(separator: " ")
    }

    private static let locale = Locale(identifier: "en_GB")

    private static func day(_ date: Date) -> String {
        date.formatted(.dateTime.day().month(.abbreviated).year().locale(locale))
    }

    private static func time(_ date: Date) -> String {
        date.formatted(.dateTime.hour().minute().locale(locale))
    }
}
