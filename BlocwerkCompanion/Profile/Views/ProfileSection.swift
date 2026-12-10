import Foundation

/// The profile page's screens, as the web's tabs: how the app behaves, the account, and the TopLogger import.
enum ProfileSection: String, CaseIterable, Identifiable {
    case app
    case account
    case topLogger

    var id: Self { self }

    var title: String {
        switch self {
        case .app: "App"
        case .account: "Account"
        case .topLogger: "TopLogger"
        }
    }

    /// The tabs this account gets: no TopLogger tab when the instance says the import is off for it.
    static func available(for account: Account?) -> [ProfileSection] {
        allCases.filter { $0 != .topLogger || (account?.offersTopLoggerImport ?? true) }
    }

    /// This section, or App when the account does not get it.
    func shown(for account: Account?) -> ProfileSection {
        Self.available(for: account).contains(self) ? self : .app
    }
}
