import Foundation

extension DebugLaunch {
    /// `-bwTabSamples home,session,opened` shows the bottom bar's Home and Session items without an instance, and the
    /// session bar as if the Session item had just been tapped.
    static var tabSamples: Set<String>? {
        #if DEBUG
        UserDefaults.standard.string(forKey: "bwTabSamples").map { Set($0.split(separator: ",").map(String.init)) }
        #else
        nil
        #endif
    }

    static let sampleSession = ClimbingSession(
        id: UUID(), wallId: sampleWallId, startedAt: .now, endedAt: nil, wallName: "Home Wall")

    static let sampleWallId = UUID(uuidString: "00000000-0000-0000-0000-0000000000a1")!
}
