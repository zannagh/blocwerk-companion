/// The sections of one floor in the list, or those on none.
struct GymMapListed: Identifiable, Sendable {
    let id: String
    let name: String?
    let sections: [GymSection]
}
