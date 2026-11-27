import Foundation

/// The mock scan is there in the simulator and in debug builds; in release builds only when
/// the developer setting is on.
enum MockScanAvailability {
    static let settingKey = "mockScanEnabled"

    static var isBuiltIn: Bool {
        #if targetEnvironment(simulator) || DEBUG
        true
        #else
        false
        #endif
    }

    static func isEnabled(setting: Bool) -> Bool {
        isBuiltIn || setting
    }
}
