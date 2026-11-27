struct DeviceInfo: Codable, Equatable, Sendable {
    /// For example `iPhone18,1`.
    var model: String
    var osVersion: String
}
