import Foundation
import Observation

/// Suggesting a gym, as the web does it: the similar gyms are shown first, and the reader's own suggestions with their
/// answers.
@MainActor
@Observable
final class GymSuggestModel {
    var name = ""
    var street = ""
    var town = ""
    var website = ""
    var relation = GymRelation.climber
    var reason = ""
    /// The gyms with a similar name in the town; nil until they were asked for with what is typed now.
    private(set) var similar: [Gym]?
    private(set) var suggestions: [GymSuggestion] = []
    private(set) var readError: String?
    /// The instance has no route for suggestions.
    private(set) var isUnsupported = false
    private(set) var error: String?
    private(set) var said: String?
    private(set) var isBusy = false

    /// The list was read at least once, so a suggestion that is new after a lost answer can be told apart.
    private var isRead = false

    private let service: any GymService

    init(service: any GymService) {
        self.service = service
    }

    static let readAgain = "No answer came from the instance. Your suggestions were read again and show what stands now."
    static let unknown = "No answer came, so it may or may not have been done. Pull down to read your suggestions again."

    var isComplete: Bool {
        trimmed(name).count >= 2 && !trimmed(town).isEmpty && !trimmed(reason).isEmpty
    }

    var address: String {
        trimmed(street).isEmpty ? trimmed(town) : "\(trimmed(street)), \(trimmed(town))"
    }

    /// A changed name or town was not checked yet.
    func changed() {
        (similar, error) = (nil, nil)
    }

    @discardableResult
    func load() async -> Bool {
        do {
            let found = try await service.suggestions()
            (suggestions, isUnsupported, isRead) = (found ?? [], found == nil, true)
            readError = nil
            return true
        } catch {
            if !Task.isCancelled {
                readError = ActivityError.message(for: error, doing: "load your suggestions")
            }
            return false
        }
    }

    /// An answer for a name or town changed meanwhile is dropped.
    func check() async {
        guard isComplete, !isBusy else {
            return
        }
        (isBusy, error, said) = (true, nil, nil)
        defer { isBusy = false }
        let asked = (name, town)
        do {
            let found = try await service.search(name: trimmed(name), town: trimmed(town))
            similar = asked == (name, town) ? found : nil
        } catch {
            self.error = SectionChangeError.message(for: error, failed: "The gyms were not searched")
        }
    }

    func send() async {
        guard isComplete, similar != nil else {
            return
        }
        let draft = GymSuggestionDraft(
            name: trimmed(name), address: address, website: trimmed(website), relation: relation, reason: trimmed(reason))
        let known = isRead ? Set(suggestions.map(\.id)) : nil
        await run(failed: "The suggestion was not sent") {
            try await service.suggest(draft)
            sent()
        }
        // The answer was lost but it arrived: the form is emptied, so that one more tap does not send it twice.
        if let known, error == Self.readAgain,
            suggestions.contains(where: { !known.contains($0.id) && $0.name == draft.name }) {
            error = nil
            sent()
        }
    }

    func takeBack(_ id: UUID) async {
        await run(failed: "The suggestion was not taken back") {
            try await service.takeBack(suggestion: id)
            said = "Taken back."
        }
    }

    private func sent() {
        (name, street, town, website, reason, similar) = ("", "", "", "", "", nil)
        said = "Suggestion sent."
    }

    private func trimmed(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func run(failed: String, _ change: () async throws -> Void) async {
        guard !isBusy else {
            return
        }
        (isBusy, error, said) = (true, nil, nil)
        defer { isBusy = false }
        do {
            try await change()
            await load()
        } catch {
            if APIError.isRefusal(error) {
                self.error = SectionChangeError.message(for: error, failed: failed)
            } else {
                // The instance may have done it all the same: what stands is read, never guessed.
                self.error = await load() ? Self.readAgain : Self.unknown
            }
        }
    }
}
