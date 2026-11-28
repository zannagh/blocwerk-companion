import Foundation

extension CredentialStore {
    /// Saves the key of `instance` again, which applies the protection that is current (behind Face ID or not). A
    /// missing key stays missing.
    func reprotect(for instance: URL) throws {
        if let key = try key(for: instance) {
            try save(key, for: instance)
        }
    }
}
