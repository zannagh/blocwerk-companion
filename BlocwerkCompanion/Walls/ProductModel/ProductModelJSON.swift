import Foundation

/// One JSON object of the file, read without trusting any of its kinds.
struct ProductModelJSON {
    private let values: [String: Any]

    init?(_ value: Any?) {
        guard let values = value as? [String: Any] else {
            return nil
        }
        self.values = values
    }

    var keys: Set<String> {
        Set(values.keys)
    }

    func has(_ key: String) -> Bool {
        values[key] != nil
    }

    func object(_ key: String) throws -> ProductModelJSON {
        try required(ProductModelJSON(values[key]))
    }

    /// A list of exactly one object, as the server writes every list but two.
    func only(_ key: String) throws -> ProductModelJSON {
        let all = try objects(key)
        return try required(all.count == 1 ? all[0] : nil)
    }

    func objects(_ key: String) throws -> [ProductModelJSON] {
        let list = try required(values[key] as? [Any])
        return try list.map { try required(ProductModelJSON($0)) }
    }

    func int(_ key: String, or fallback: Int? = nil) throws -> Int {
        guard let value = values[key] else {
            return try required(fallback)
        }
        return try required((value as? NSNumber).flatMap { Int(exactly: $0.doubleValue) })
    }

    func numbers(_ key: String) throws -> [Double] {
        try required(values[key] as? [NSNumber]).map(\.doubleValue)
    }

    func string(_ key: String) -> String? {
        values[key] as? String
    }

    private func required<T>(_ value: T?) throws -> T {
        guard let value else {
            throw ProductModelReadError()
        }
        return value
    }
}
