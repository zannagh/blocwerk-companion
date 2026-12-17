import Foundation

extension Account {
    private enum CodingKeys: String, CodingKey {
        case id, displayName, email, avatarUrl, keyName, topLoggerImport, termsAcceptedAt
    }

    /// An absent `termsAcceptedAt` is an older instance (`.unknown`); a null one is an account that has not agreed.
    init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let terms: TermsStatus
        if !values.contains(.termsAcceptedAt) {
            terms = .unknown
        } else if let stamp = try values.decodeIfPresent(String.self, forKey: .termsAcceptedAt) {
            terms = .agreed(stamp)
        } else {
            terms = .pending
        }
        self.init(
            id: try values.decode(UUID.self, forKey: .id),
            displayName: try values.decode(String.self, forKey: .displayName),
            email: try values.decodeIfPresent(String.self, forKey: .email),
            avatarUrl: try values.decodeIfPresent(String.self, forKey: .avatarUrl),
            keyName: try values.decode(String.self, forKey: .keyName),
            terms: terms,
            topLoggerImport: try values.decodeIfPresent(Bool.self, forKey: .topLoggerImport))
    }
}
