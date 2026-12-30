import Foundation

extension TrainingRights {
    /// What "Somebody else" still has to say, in the website's words; nil when nothing.
    var missing: String? {
        switch source {
        case .notStated: "Say where the photo comes from."
        case .permission where Self.isBlank(detail): "Say who gave you permission."
        case .other where Self.isBlank(detail): "Describe why you may share this photo."
        case .openLicence where licenceName == nil: "Choose the licence. Other licences go under \"Other\"."
        case .openLicence where Self.isBlank(licenceText): "Add the licence text or the notice that came with the photo."
        case .openLicence where Self.isBlank(authorCredit): "Name the author to credit."
        default: nil
        }
    }

    private static func isBlank(_ text: String?) -> Bool {
        text?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true
    }
}
