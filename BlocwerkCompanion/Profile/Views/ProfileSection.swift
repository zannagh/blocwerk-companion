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
}
