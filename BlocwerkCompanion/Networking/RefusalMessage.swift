import Foundation

/// Reads the sentence out of an `{ "message": … }` answer.
enum RefusalMessage {
    private struct Body: Decodable {
        var message: String?
    }

    static func read(from data: Data) -> String? {
        guard let message = (try? JSONDecoder().decode(Body.self, from: data))?.message?.trimmingCharacters(in: .whitespacesAndNewlines),
            !message.isEmpty
        else {
            return nil
        }
        return message
    }
}
