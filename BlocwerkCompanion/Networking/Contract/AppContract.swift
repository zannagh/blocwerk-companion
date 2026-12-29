import Foundation

/// The contract version this app was built against, and how it says so to an instance.
enum AppContract {
    /// Raise it when the app starts to rely on something a newer server added (its `docs/openapi/README.md`).
    static let text = "1.1.0"
    static let version = ContractVersion(text)!

    static let headerName = "X-Blocwerk-Client"

    /// `ios/0.3 (contract 1.1.0)`: platform, app version, contract version.
    static var headerValue: String {
        let app = AppInfo.version.split(separator: " ").first.map(String.init) ?? "0"
        return "ios/\(app) (contract \(text))"
    }
}

extension URLRequest {
    /// For every request to an instance's API.
    mutating func identifyApp() {
        setValue(AppContract.headerValue, forHTTPHeaderField: AppContract.headerName)
    }
}
