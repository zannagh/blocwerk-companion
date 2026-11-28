import Foundation

/// What the Activity tab shows while its data comes in.
enum ActivityLoadState<Value> {
    case loading
    case loaded(Value)
    case failed(String)
}
