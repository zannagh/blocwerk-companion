import Foundation

/// The contract version this app was built against, and how it says so to an instance.
enum AppContract {
    /// The oldest contract version whose routes this app needs, not the newest it knows: an instance below it is said to
    /// be older than the app. Raise it only when the app stops working without something a newer server added.
    static let text = "1.0.0"
    static let version = ContractVersion(text)!

    static let headerName = "X-Blocwerk-Client"

    /// `ios/0.3 (contract 1.1.0)`: platform, app version, contract version.
    static var headerValue: String {
        let app = AppInfo.version.split(separator: " ").first.map(String.init) ?? "0"
        return "ios/\(app) (contract \(text))"
    }
}

extension AppContract {
    /// A request made by another build of the app, for example a background task left from before an update.
    static func isFromAnotherBuild(_ request: URLRequest?) -> Bool {
        request?.value(forHTTPHeaderField: headerName).map { $0 != headerValue } ?? false
    }
}

extension URLRequest {
    /// For every request to an instance's API.
    mutating func identifyApp() {
        setValue(AppContract.headerValue, forHTTPHeaderField: AppContract.headerName)
    }
}
