/// Describes the recording device and app for the manifest.
struct CaptureDevice: Equatable, Sendable {
    var model: String
    var osVersion: String
    var appVersion: String
    var appBuild: String
}
