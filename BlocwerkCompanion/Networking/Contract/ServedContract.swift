/// The versions an instance serves (`GET /api/v1/info`).
struct ServedContract: Equatable, Sendable {
    let current: ContractVersion
    let oldest: ContractVersion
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
