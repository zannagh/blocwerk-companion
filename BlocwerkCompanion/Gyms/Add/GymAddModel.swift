import Foundation
import Observation

/// "Add a gym", as the website: the gyms with a similar name in the town first, then the gym is added.
@MainActor
@Observable
final class GymAddModel {
    static let unknown = "No answer came, so the gym may or may not have been added. Tap Continue to look for it."
    static let offline = "The instance could not be reached. Try again when you are online."

    var name = ""
    var street = ""
    var town = ""
    /// The gyms with a similar name in the town; nil until they were asked for with what is typed now.
    private(set) var similar: [Gym]?
    /// The instance said the gym is listed: the next tap adds it anyway.
    private(set) var isListed = false
    /// Refused for who asks: only suggesting is left.
    private(set) var mayNotAdd = false
    /// Refused until the account agrees to the community rules: the page asks.
    private(set) var needsTerms = false
    private(set) var error: String?
    private(set) var isBusy = false

    private let service: any GymService

    init(service: any GymService) {
        self.service = service
    }

    var isComplete: Bool {
        trimmed(name).count >= 2 && !trimmed(street).isEmpty && !trimmed(town).isEmpty
    }

    var buttonWords: String {
        guard let similar else {
            return "Continue"
        }
        if isListed {
            return "Add anyway"
        }
        return similar.isEmpty ? "Add the gym" : "None of these: add the gym"
    }

    /// A changed name or town was not checked yet.
    func changed() {
        (similar, error, isListed) = (nil, nil, false)
    }

    func check() async {
        guard isComplete, !isBusy else {
            return
        }
        (isBusy, error) = (true, nil)
        defer { isBusy = false }
        await search()
    }

    /// The new gym's id; nil when it was not added.
    func add() async -> UUID? {
        guard isComplete, similar != nil, !isBusy else {
            return nil
        }
        (isBusy, error, needsTerms) = (true, nil, false)
        defer { isBusy = false }
        // Gyms shown above the button, or the instance's own word, are the warning: the tap goes on.
        let gym = NewGym(
            name: trimmed(name), address: "\(trimmed(street)), \(trimmed(town))",
            addAnyway: isListed || similar?.isEmpty == false)
        let asked = (name, town)
        do {
            return try await service.add(gym)
        } catch {
            // A name or town changed meanwhile was not checked: the answer is not about it.
            if asked == (name, town) {
                await take(error)
            }
        }
        return nil
    }

    private func take(_ failure: any Error) async {
        switch failure {
        case GymAddRefusal.listedAlready(let words):
            // Looked for again, so that the gym it speaks of is named above the button.
            let asked = (name, town)
            await search()
            if asked == (name, town) {
                (similar, error, isListed) = (similar ?? [], words, true)
            }
        case GymAddRefusal.notAllowed(let words):
            (error, mayNotAdd) = (words, true)
        case GymAddRefusal.termsNotAccepted(let words):
            (error, needsTerms) = (words, true)
        case let refused where APIError.isRefusal(refused):
            error = SectionChangeError.message(for: refused, failed: "The gym was not added")
        case let unsent as URLError where Self.neverSent.contains(unsent.code):
            error = Self.offline
        default:
            (similar, isListed, error) = (nil, false, Self.unknown)
        }
    }

    /// Failures before a connection was made, so nothing was added.
    private static let neverSent: Set<URLError.Code> = [
        .notConnectedToInternet, .cannotFindHost, .cannotConnectToHost, .dnsLookupFailed, .dataNotAllowed,
        .internationalRoamingOff,
    ]

    private func search() async {
        let asked = (name, town)
        do {
            let found = try await service.search(name: trimmed(name), town: trimmed(town))
            // An answer for a name or town changed meanwhile is dropped.
            similar = asked == (name, town) ? found : nil
        } catch {
            self.error = SectionChangeError.message(for: error, failed: "The gyms were not searched")
        }
    }

    private func trimmed(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
