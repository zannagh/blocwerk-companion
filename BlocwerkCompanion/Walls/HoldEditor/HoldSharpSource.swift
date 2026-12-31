import Foundation

/// What the editor's sharp picture is made of: the open photo's scan zoom and where its tiles come from.
struct HoldSharpSource: Equatable, Sendable {
    let panel: ScanViewPanel
    let fetch: @Sendable (String) async -> Data?

    static func == (one: HoldSharpSource, other: HoldSharpSource) -> Bool {
        one.panel == other.panel
    }
}
