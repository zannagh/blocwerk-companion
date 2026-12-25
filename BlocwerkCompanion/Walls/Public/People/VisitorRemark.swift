import Foundation

/// A comment a visitor may read, under the author's name or a made-up one, with its day and never the time.
struct VisitorRemark: Decodable, Equatable, Sendable {
    let name: String
    let madeUp: Bool
    let text: String
    let on: CalendarDay
}
