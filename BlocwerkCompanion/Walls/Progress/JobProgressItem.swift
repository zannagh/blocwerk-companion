import Foundation

/// One background job of a wall as the progress route reports it. Only what the app shows is read; a number the server
/// writes as text (its schema allows it) is read too, and a field of an unexpected shape reads as unknown.
struct JobProgressItem: Decodable, Equatable, Sendable, Identifiable {
    let id: String
    /// `holdDetection`, `holdOutline`, `gpuScan`, ... (the server's `JobKinds`).
    let kind: String
    /// `queued`, `running`, `succeeded`, `skipped`, `failed` or `cancelled`.
    let state: String
    let detail: String?
    let step: Int?
    let totalSteps: Int?
    let percent: Double?
    /// Seconds until the current stage ends; nil when unknown.
    let etaSeconds: Double?

    init(
        id: String, kind: String, state: String, detail: String? = nil, step: Int? = nil, totalSteps: Int? = nil,
        percent: Double? = nil, etaSeconds: Double? = nil
    ) {
        self.id = id
        self.kind = kind
        self.state = state
        self.detail = detail
        self.step = step
        self.totalSteps = totalSteps
        self.percent = percent
        self.etaSeconds = etaSeconds
    }

    private enum Keys: String, CodingKey {
        case id, kind, state, detail, step, totalSteps, percent, etaSeconds
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: Keys.self)
        id = try container.decode(String.self, forKey: .id)
        kind = try container.decode(String.self, forKey: .kind)
        state = try container.decode(String.self, forKey: .state)
        detail = try? container.decodeIfPresent(String.self, forKey: .detail)
        step = Self.number(container, .step).map { Int($0) }
        totalSteps = Self.number(container, .totalSteps).map { Int($0) }
        percent = Self.number(container, .percent)
        etaSeconds = Self.number(container, .etaSeconds)
    }

    var isActive: Bool {
        state == "queued" || state == "running"
    }

    private static func number(_ container: KeyedDecodingContainer<Keys>, _ key: Keys) -> Double? {
        if let value = try? container.decodeIfPresent(Double.self, forKey: key) {
            return value
        }
        return (try? container.decodeIfPresent(String.self, forKey: key)).flatMap { Double($0) }
    }
}

/// `GET /api/v1/walls/{w}/progress`: the running jobs first, then those that ended within the last hour.
struct JobProgressSnapshot: Decodable, Equatable, Sendable {
    let jobs: [JobProgressItem]
}
