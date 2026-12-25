/// What "Find colours" did with the holds that had none.
struct HoldColorSuggestion: Decodable, Sendable {
    let considered: Int
    let proposed: Int
    let fromLinked: Int
    let leftUnset: Int

    var summary: String {
        let found = proposed + fromLinked
        if considered == 0 {
            return "Every hold has a colour already."
        }
        if found == 0 {
            return "No colour could be suggested: the photos were not clear enough."
        }
        let holds = considered == 1 ? "hold" : "holds"
        let done = "\(found) of \(considered) \(holds) without a colour got a suggested one."
        return leftUnset == 0 ? done : "\(done) For \(leftUnset) the photo was not clear enough."
    }
}
