import Foundation

/// A photo's source statement, read and written as the web's form has it.
struct TrainingRights: Codable, Hashable, Sendable {
    var source: TrainingSource
    var detail: String?
    var licenceName: String?
    var licenceText: String?
    var authorCredit: String?
    var accepted: Bool

    static let empty = TrainingRights(
        source: .notStated, detail: nil, licenceName: nil, licenceText: nil, authorCredit: nil, accepted: false)
}
