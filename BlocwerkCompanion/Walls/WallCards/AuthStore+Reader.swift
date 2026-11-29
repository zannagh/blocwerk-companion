import Foundation

/// The signed-in reader's id, for the rules that name a person (update mode's admin).
extension AuthStore {
    var readerId: UUID? {
        if case .signedIn(let account?) = state {
            return account.id
        }
        return nil
    }
}
