/// What the hold editor is editing, and with it what it offers: a wall's holds have boulders, marks and relations to one
/// another; a training photo's labels have none of that.
enum HoldEditorOffers: Sendable {
    case wall, labels
    /// Labels on an instance that can cut and join them.
    case cuttableLabels

    /// The "Changed" mark.
    var marks: Bool { self == .wall }
    /// Saying which hold another one sits on.
    var stacking: Bool { self == .wall }
    /// Which boulders use a hold, and the heat map of that.
    var boulders: Bool { self == .wall }
    /// Cutting, joining and, on a wall, virtual holds.
    var joins: Bool { self != .labels }
    /// Pull directions, squeeze axes and products; labels have the two arrows where the instance says so.
    var directions: Bool { self == .wall }
    /// Products and virtual holds.
    var products: Bool { self == .wall }

    /// What VoiceOver calls the photo.
    var photoName: String {
        self == .wall ? "Panel photo" : "Training photo"
    }

    /// The highlights, in the order of the Layers sheet.
    var highlights: [HighlightKey] {
        self == .wall ? [.changes, .usage, .missing, .suggested] : [.unchecked, .missing]
    }
}
