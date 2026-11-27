import Foundation
import Testing
@testable import Blocwerk

struct InstanceTests {
    @Test(arguments: [
        ("https://blocwerk.app", "https://blocwerk.app"),
        ("  blocwerk.app/ ", "https://blocwerk.app"),
        ("HTTPS://climb.example:8443/wall/", "https://climb.example:8443/wall"),
    ])
    func normalisesAddresses(input: String, expected: String) {
        #expect(InstanceURL.parse(input)?.absoluteString == expected)
    }

    @Test(arguments: [
        "", "   ", "http://blocwerk.app", "ftp://blocwerk.app", "https://user:pw@blocwerk.app",
        "https://blocwerk.app?x=1", "https://", "two words",
    ])
    func rejectsUnusableAddresses(input: String) {
        #expect(InstanceURL.parse(input) == nil)
    }

    @Test @MainActor func settingsKeepTheLastValidAddress() throws {
        let suite = "tests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        let settings = AppSettings(defaults: defaults)
        #expect(settings.instanceURL == nil)
        #expect(settings.setInstance("climb.example"))
        #expect(!settings.setInstance("http://climb.example"))
        #expect(AppSettings(defaults: defaults).instanceURL?.absoluteString == "https://climb.example")
    }

    @Test func buildsRequestsBelowTheBaseURL() throws {
        let base = try #require(InstanceURL.parse("climb.example/wall"))
        let request = URLSessionInstanceClient(baseURL: base).request(path: "api/captures", method: "POST", body: nil)

        #expect(request.url?.absoluteString == "https://climb.example/wall/api/captures")
        #expect(request.httpMethod == "POST")
    }
}
