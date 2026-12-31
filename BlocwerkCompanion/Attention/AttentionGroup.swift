/// One group of the page: its heading and its entries.
struct AttentionGroup: Equatable, Sendable, Identifiable {
    static let headings = [
        ("Reports", "Reports"), ("PeopleAsking", "People asking"), ("WallsAndBoulders", "Your walls and boulders"),
        ("Approvals", "Photos and products to approve"), ("NewGyms", "New gyms"),
    ]

    let title: String
    let entries: [AttentionEntry]

    var id: String { title }
}
