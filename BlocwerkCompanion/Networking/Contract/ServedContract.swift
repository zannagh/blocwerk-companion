/// The versions an instance serves (`GET /api/v1/info`).
struct ServedContract: Equatable, Sendable {
    let current: ContractVersion
    let oldest: ContractVersion

    /// A vote in a gym section may be a grade in between. A server below 1.2.0 refuses one there.
    var takesInBetweenGradesInGyms: Bool {
        current >= ContractVersion(major: 1, minor: 2)
    }

    /// A boulder of a gym's section has a place on the map. A server below 1.10.0 ignores one that is sent.
    var takesPlacesInSections: Bool {
        current >= ContractVersion(major: 1, minor: 10)
    }

    /// The people who run a gym may add a wall to it from the app.
    var takesWallsInGyms: Bool {
        current >= ContractVersion(major: 1, minor: 11)
    }

    /// Any account may add gyms of its own, up to a limit. Below 1.23.0 the app only suggests one.
    var letsAccountsAddGyms: Bool {
        current >= ContractVersion(major: 1, minor: 23)
    }

    /// A gym section has a feed (`/changes`, `/feed/stream` under its id), with grade discussions in it.
    var feedsSections: Bool {
        current >= ContractVersion(major: 1, minor: 23)
    }

    /// A wall shows its own version of a hold product, on a route of its own.
    var showsWallProducts: Bool {
        current >= ContractVersion(major: 1, minor: 25)
    }

    /// A scanned hold's 3D shape can be linked to a hold product on a wall.
    var takesHoldModels: Bool {
        current >= ContractVersion(major: 1, minor: 27)
    }

    /// A wall's admins see the account's name and address of who asks to join; the request says the person was told.
    var showsRequesterAccounts: Bool {
        current >= ContractVersion(major: 1, minor: 28)
    }

    /// A save can end a hold's suggested pull direction, and say that a pull is a kept one.
    var endsPullSuggestions: Bool {
        current >= ContractVersion(major: 1, minor: 21)
    }

    /// The look-over's "settle all" takes unsure links. A server below 1.22.0 refuses them.
    var settlesUnsureLinks: Bool {
        current >= ContractVersion(major: 1, minor: 22)
    }
}

extension ServedContract: Decodable {
    private enum CodingKeys: String, CodingKey {
        case contractVersion
        case oldestContractVersion
    }

    init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        guard let current = ContractVersion(try values.decode(String.self, forKey: .contractVersion)),
              let oldest = ContractVersion(try values.decode(String.self, forKey: .oldestContractVersion))
        else {
            throw DecodingError.dataCorrupted(.init(codingPath: values.codingPath, debugDescription: "Not a version."))
        }
        self.init(current: current, oldest: oldest)
    }
}
