import Foundation

/// A bundled font and the licence file shipped next to it.
struct FontLicence: Identifiable, Sendable {
    let name: String
    let resource: String

    var id: String { resource }

    var text: String? {
        Bundle.main.url(forResource: resource, withExtension: "txt")
            .flatMap { try? String(contentsOf: $0, encoding: .utf8) }
    }

    static let all = [
        FontLicence(name: "Bricolage Grotesque", resource: "OFL-BricolageGrotesque"),
        FontLicence(name: "Manrope", resource: "OFL-Manrope"),
    ]
}
