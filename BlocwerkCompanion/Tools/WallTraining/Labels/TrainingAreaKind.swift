import Foundation

/// What an area of a training photo says, as the web's area editor names it.
enum TrainingAreaKind: String, Codable, CaseIterable, Hashable, Sendable {
    /// A volume: a large shape holds are screwed onto, labelled as its own class.
    case volume = "Volume"
    /// Pixels to leave out of training (a person, a mat, another wall).
    case ignore = "Ignore"
    /// Every hold in here is checked: a spot without a hold really has none.
    case checked = "Checked"

    var title: String {
        switch self {
        case .volume: "Volume"
        case .ignore: "Ignore"
        case .checked: "Checked"
        }
    }
}
