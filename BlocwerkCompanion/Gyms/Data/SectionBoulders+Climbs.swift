import Foundation

extension SectionBoulders {
    /// The boulders with the reader's climbs that this read does not have yet; the better result stays.
    func boulders(with climbs: [UUID: AscentType]) -> [SectionBoulder] {
        boulders.map { boulder in
            var boulder = boulder
            if let mine = climbs[boulder.id], mine.beats(boulder.myBest) {
                boulder.myBest = mine
            }
            return boulder
        }
    }
}
