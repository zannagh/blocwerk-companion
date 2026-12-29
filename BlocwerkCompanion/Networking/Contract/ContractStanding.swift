/// How this app and an instance stand to each other. "Supported" means only "works against that instance".
enum ContractStanding: Equatable, Sendable {
    case compatible
    /// The instance implements an older version than the app was built against: some things may not work.
    case serverOlder
    /// The app's version lies before the oldest the instance serves.
    case updateRequired

    static func of(app: ContractVersion, served: ServedContract) -> ContractStanding {
        if app < served.oldest {
            return .updateRequired
        }
        return served.current < app ? .serverOlder : .compatible
    }
}
