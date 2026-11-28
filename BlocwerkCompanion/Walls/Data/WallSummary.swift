import Foundation

/// What the wall list's card shows of a wall.
struct WallSummary: Hashable, Sendable, Identifiable {
    let id: UUID
    let name: String
    /// The wall's own photo, else its first panel's; nil without one.
    let photoSha: String?
    /// Its active boulders, or nil when the boulders were not read.
    let boulderCount: Int?
    /// Its members, as the web card shows them; nil where the list does not say.
    var memberCount: Int?

    init(id: UUID, name: String, photoSha: String?, boulderCount: Int?, memberCount: Int? = nil) {
        self.id = id
        self.name = name
        self.photoSha = photoSha
        self.boulderCount = boulderCount
        self.memberCount = memberCount
    }

    /// A card of the device key's wall list.
    init(meWall: MeWall) {
        self.init(
            id: meWall.id, name: meWall.name, photoSha: meWall.hasPhoto ? meWall.photoSha : nil,
            boulderCount: nil, memberCount: meWall.memberCount)
    }

    /// The card of a wall, as the offline client's `WallSummaries.Summarise` builds it. The documents are already
    /// per reader class, so a draft in them is the reader's to see.
    init(wall: WallDocument, boulders: BouldersDocument?) {
        let firstPanel = wall.panels
            .sorted { ($0.row, $0.col) < ($1.row, $1.col) }
            .first { $0.sha != nil }
        self.init(
            id: wall.wallId,
            name: wall.name,
            photoSha: wall.photoSha ?? firstPanel?.sha,
            boulderCount: boulders?.boulders.count { !$0.isArchived })
    }

    /// "2 members" as on the web card, else the boulder count the documents give.
    var countText: String? {
        if let memberCount {
            return memberCount == 1 ? "1 member" : "\(memberCount) members"
        }
        return boulderCount.map { $0 == 1 ? "1 boulder" : "\($0) boulders" }
    }
}
