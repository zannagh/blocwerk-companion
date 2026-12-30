import Foundation
import Testing
@testable import Blocwerk

/// What somebody reads who chose their usual scale in gyms with grades of their own.
struct GradeReaderTests {
    private let usual = GradeReader(seesLevels: false)

    private func level(to: String? = "6B", exact: Bool) -> BoulderLevel {
        BoulderLevel(id: UUID(), name: "Yellow", from: "6A", to: to, exact: exact)
    }

    @Test func aRoughGradeIsMarkedAndAnOpenTopSaysFromWhere() {
        #expect(usual.shown(grade: "6B", level: level(exact: false)) == "~6B")
        #expect(usual.shown(grade: "7B", level: level(to: nil, exact: false)) == "≥ 7B")
        #expect(usual.shown(grade: "6C", level: level(exact: true)) == "6C")
        #expect(usual.shown(grade: "6A", level: nil) == "6A")
        #expect(usual.onDot(grade: "6B", level: level(exact: false)) == "~6B")
        #expect(usual.level(level(exact: true)) == nil)
        #expect(GradeReader().shown(grade: "6B", level: level(exact: false)) == "Yellow")
    }

    @Test func thePageSaysTheRangeOnlyBesideARoughGrade() {
        #expect(usual.about(level(exact: false), grade: "6B") == "6A to 6B")
        #expect(usual.about(level(exact: true), grade: "7A") == nil)
        #expect(GradeReader().about(level(exact: true), grade: "7A") == "Level Yellow: 6A to 6B · hard for its level")
    }

    @Test func theProfileIsRememberedForTheInstance() throws {
        let defaults = try #require(UserDefaults(suiteName: "grade-reader-\(UUID().uuidString)"))
        let instance = "one"
        var profile = try DocumentDecoder.decode(MeProfile.self, from: Data("""
            {"id":"\(UUID().uuidString)","name":"A","accountName":"A","role":"User","memberSince":"2026-01-01T00:00:00Z",
             "gradeScale":"v","gymGrades":"usual","notifications":{}}
            """.utf8))
        GradeScalePreference.remember(profile, instance: instance, defaults: defaults)
        #expect(!GradeScalePreference.seesLevels(instance: instance, defaults: defaults))
        #expect(!GradeScalePreference.prefersFont(instance: instance, defaults: defaults))
        #expect(GradeScalePreference.seesLevels(instance: "other", defaults: defaults))
        profile = profile.applying(ProfilePatch(gymGrades: "gym"))
        GradeScalePreference.remember(profile, instance: instance, defaults: defaults)
        #expect(GradeScalePreference.seesLevels(instance: instance, defaults: defaults))
    }

    @Test func aVisitorSeesTheGymsLevelsAfterASignOut() throws {
        let defaults = try #require(UserDefaults(suiteName: "grade-reader-\(UUID().uuidString)"))
        defaults.set(true, forKey: "gymGrades.one")
        #expect(!GradeScalePreference.seesLevels(instance: "one", isSignedIn: true, defaults: defaults))
        #expect(GradeScalePreference.seesLevels(instance: "one", isSignedIn: false, defaults: defaults))
    }

    @Test func thePatchNamesTheChoiceAndOnlyWhenMade() throws {
        let body = { (patch: ProfilePatch) in String(decoding: try JSONEncoder().encode(patch), as: UTF8.self) }
        #expect(try body(ProfilePatch(gymGrades: "usual")) == #"{"gymGrades":"usual"}"#)
        #expect(try body(ProfilePatch(gradeScale: "v")) == #"{"gradeScale":"v"}"#)
    }

    @Test func theKeptFilterAsksForLevelsOnlyWhereTheyAreSeen() {
        let gym = UUID()
        #expect(GymPaths.mapFilter(gym).hasSuffix("/map-filter?levels=true"))
        #expect(GymPaths.mapFilter(gym, levels: false).hasSuffix("/map-filter"))
    }
}
