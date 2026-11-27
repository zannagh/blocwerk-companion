import UIKit

extension CaptureDevice {
    @MainActor
    static var current: CaptureDevice {
        CaptureDevice(
            model: hardwareIdentifier,
            systemVersion: UIDevice.current.systemVersion,
            appVersion: "\(AppInfo.version) (\(AppInfo.build))")
    }

    /// For example `iPhone18,1`.
    private static var hardwareIdentifier: String {
        var info = utsname()
        uname(&info)
        return withUnsafeBytes(of: &info.machine) { buffer in
            String(decoding: buffer.prefix { $0 != 0 }, as: UTF8.self)
        }
    }
}
