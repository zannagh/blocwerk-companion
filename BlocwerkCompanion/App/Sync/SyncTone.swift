import Foundation

/// How a status reads, which sets its colour: the web pill's `ok`, `info`, `warn` and `error`.
enum SyncTone: Equatable {
    case ok
    case info
    case warn
    case error
}
