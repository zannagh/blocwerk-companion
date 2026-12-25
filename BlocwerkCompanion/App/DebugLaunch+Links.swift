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

    /// `-bwOpenLinkAgain YES`: the same link once more, eight seconds later.
    static var opensLinkAgain: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "bwOpenLinkAgain")
        #else
        false
        #endif
    }

    /// `-bwVisitSample YES`: visitor links answer from a sample instead of the network.
    static var visitSample: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "bwVisitSample")
        #else
        false
        #endif
    }
}
