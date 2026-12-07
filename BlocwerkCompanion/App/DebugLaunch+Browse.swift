import Foundation

/// Debug launch arguments for the boulder browser.
extension DebugLaunch {
    /// `-bwBrowse holds|styles|all|style:<label>|hold:<label>`: the browser level the boulder list opens on.
    static var browse: BoulderBrowse? {
        #if DEBUG
        guard let value = UserDefaults.standard.string(forKey: "bwBrowse") else {
            return nil
        }
        switch value {
        case "holds": return .holdTypes
        case "styles": return .styles
        case "all": return .list(.all)
        default: break
        }
        let parts = value.split(separator: ":", maxSplits: 1).map(String.init)
        guard parts.count == 2 else {
            return nil
        }
        let options = parts[0] == "style" ? BoulderStyleFlags.all : BoulderHoldTypeFlags.all
        guard let option = options.first(where: { $0.label.lowercased() == parts[1].lowercased() }) else {
            return nil
        }
        return .list(parts[0] == "style" ? .style(option) : .holdType(option))
        #else
        nil
        #endif
    }

    /// `-bwArchiveOpen YES`: the list's Archive section starts open.
    static var archiveOpen: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "bwArchiveOpen")
        #else
        false
        #endif
    }
}
