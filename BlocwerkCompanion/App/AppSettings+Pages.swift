import Foundation

extension AppSettings {
    /// A page of the configured Blocwerk instance, for example `/walls`.
    func pageURL(_ path: String) -> URL? {
        instanceURL?.appending(path: path)
    }
}
