/// What an entry is, in the server's words, and what the website calls it.
enum AttentionKind: String, CaseIterable, Sendable {
    case report = "Report"
    case accessRequest = "AccessRequest"
    case gymSuggestion = "GymSuggestion"
    case wallRequest = "WallRequest"
    case gymClaim = "GymClaim"
    case wallUpdate = "WallUpdate"
    case disputedGrade = "DisputedGrade"
    case holdProduct = "HoldProduct"
    case trainingPhotos = "TrainingPhotos"
    case newGym = "NewGym"

    var name: String {
        switch self {
        case .report: "Report"
        case .accessRequest: "Access request"
        case .gymSuggestion: "Gym suggestion"
        case .wallRequest: "Another wall"
        case .gymClaim: "Gym claim"
        case .wallUpdate: "Wall update"
        case .disputedGrade: "Disputed grade"
        case .holdProduct: "Hold product"
        case .trainingPhotos: "Training photos"
        case .newGym: "New gym"
        }
    }

    /// The words of the way to its page, as the website has them.
    var linkText: String {
        switch self {
        case .report: "Open the report"
        case .accessRequest: "Open the wall"
        case .gymSuggestion: "Open the suggestion"
        case .wallRequest: "Open the request"
        case .gymClaim: "Open the claim"
        case .wallUpdate: "Review the update"
        case .disputedGrade: "Grade discussion"
        case .holdProduct: "Open hold products"
        case .trainingPhotos: "Open Wall Training"
        case .newGym: "Open the gym"
        }
    }

    /// The app can give this entry's answers itself; the others have no route and are answered on the website.
    var isAnsweredInApp: Bool {
        self == .accessRequest || self == .disputedGrade
    }
}
