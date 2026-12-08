import Foundation

/// The hold editor's sentences.
enum HoldEditorText {
    static let switchQuestion = "Unsaved hold changes on this panel will be discarded. Switch anyway?"

    static func saved(retired: [RetiredBoulder]) -> String {
        guard !retired.isEmpty else {
            return "Hold changes saved."
        }
        let names = retired.map(\.name).joined(separator: ", ")
        let who = retired.count == 1 ? "1 boulder lost a hold and is" : "\(retired.count) boulders lost a hold and are"
        return "Hold changes saved. \(who) historic now: \(names)."
    }

    static func saveLabel(_ count: Int) -> String {
        count == 1 ? "Save 1 change" : "Save \(count) changes"
    }

    static func message(for error: any Error) -> String {
        switch error {
        case APIError.rejected(let message): message
        case APIError.status(403): "You may not edit the holds of this wall."
        case APIError.status(404): "This instance does not let the app edit holds yet."
        default: "Not saved: the instance could not be reached. Try again; nothing is saved twice."
        }
    }
}
