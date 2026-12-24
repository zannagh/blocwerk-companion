/// The website's words around emptying a wall.
enum StartAgainText {
    static let about = "Did the scan go wrong, or are the photos on the wrong panels? While nobody has set a boulder here, you can "
        + "empty the wall and start again. The scan is kept: process it once more, or upload a new one."

    static let ask = "Empty this wall?"

    /// What goes, said before it.
    static func consequence(_ offer: StartAgainOffer) -> String {
        "It loses its 3D model, \(WallCount.text(offer.panels, "photo")) and \(WallCount.text(offer.holds, "hold")). Changes you made "
            + "to its holds are lost too." + (offer.angle.map { " Its angle is \($0)° again." } ?? "") + " This cannot be undone."
    }
}
