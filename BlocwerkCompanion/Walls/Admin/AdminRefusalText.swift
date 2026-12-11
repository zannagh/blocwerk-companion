import Foundation

/// The sentence of an admin refusal: `{ message }`, with the scan routes' `problems[]` after it when there are any.
enum AdminRefusalText {
    static func read(from data: Data) -> String? {
        guard let body = try? JSONDecoder().decode(AdminRefusalBody.self, from: data),
              let message = body.message?.trimmingCharacters(in: .whitespacesAndNewlines), !message.isEmpty
        else {
            return nil
        }
        let problems = (body.problems ?? []).filter { !$0.isEmpty }
        return problems.isEmpty ? message : ([message] + problems).joined(separator: "\n• ")
    }
}
