import Foundation

extension Account {
    /// The account debug screenshots show. In every build, because the sample gym's team names it.
    static let sample = Account(
        id: UUID(uuidString: "00000000-0000-0000-0000-00000000B10C") ?? UUID(),
        displayName: "Alex Climber",
        email: "alex@example.com",
        avatarUrl: nil,
        keyName: "iPhone: Alex's iPhone")
}

#if DEBUG
extension DeviceLink {
    /// The RFC 7636 example verifier, so the screenshots show the match code `1MM-SP7`.
    static func sample(instance: URL) -> DeviceLink {
        DeviceLink(
            instance: instance,
            device: "Alex's iPhone",
            state: "sample",
            pkce: PKCE(verifier: "dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk"))
    }
}
#endif
