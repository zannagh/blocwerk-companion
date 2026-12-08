import Foundation

extension DebugLaunch {
    /// `-bwOpenLink <https url>`: the app opens that link at launch, as a universal link.
    static var openLink: URL? {
        #if DEBUG
        UserDefaults.standard.string(forKey: "bwOpenLink").flatMap(URL.init(string:))
        #else
        nil
        #endif
    }
}
