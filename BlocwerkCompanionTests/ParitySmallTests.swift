import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct ParitySmallTests {
    private func boulder(name: String, grade: String? = "6B", setBy: String = "Alex") throws -> BouldersDocumentBoulder {
        let json = """
        {"id":"6b1b0c2e-1111-4a6f-9c11-000000000001","name":"\(name)","grade":\(grade.map { "\"\($0)\"" } ?? "null"),"generation":1,"draft":null,
        "isHistoric":false,"isArchived":false,"createdAt":"2026-11-01T10:00:00+00:00","publishedAt":null,"setBy":"\(setBy)","noMatch":false,
        "kickboardFootholdsOn":false,"handsFollowFeet":false,"footColorOnly":null,
        "stats":{"ascents":0,"ratingCount":0,"ratingAverage":null},"holds":[],"customRule":null,"styles":null,"parentBoulderId":null,"holdType":null,"holdTypes":null}
        """
        return try DocumentDecoder.decode(BouldersDocumentBoulder.self, from: Data(json.utf8))
    }

    @Test func theSearchFoldsCaseAndAccents() {
        #expect(BoulderListSearch.fold("Crème Brûlée STRASSE ß Łódź Øl") == "creme brulee strasse ss lodz ol")
        #expect(BoulderListSearch.terms("  Crème   6B ") == ["creme", "6b"])
        #expect(BoulderListSearch.terms("   ").isEmpty)
    }

    @Test func aSearchMatchesNameGradeSetterAndVariantsInAnyOrder() throws {
        let item = try boulder(name: "Crème brûlée", grade: "6B+", setBy: "Alex & Sam")
        func hit(_ query: String, variants: [String] = []) -> Bool {
            BoulderListSearch.matches(item, terms: BoulderListSearch.terms(query), variantNames: variants)
        }
        #expect(hit(""))
        #expect(hit("creme"))
        #expect(hit("6b+"))
        #expect(hit("sam"))
        #expect(hit("sam 6b+ BRULEE"))
        #expect(!hit("sam 7a"))
        #expect(hit("overhang", variants: ["Overhang start"]))
        #expect(!hit("overhang"))
    }

    @Test func aBoulderWithoutAGradeStillMatchesItsName() throws {
        let item = try boulder(name: "Slab", grade: nil)
        #expect(BoulderListSearch.matches(item, terms: ["slab"], variantNames: []))
        #expect(!BoulderListSearch.matches(item, terms: ["6a"], variantNames: []))
    }

    @Test func theLightboxFooterSaysTheTimeAndTheSizeAsTheWebDoes() {
        #expect(GalleryFormat.size(0) == "unknown size")
        #expect(GalleryFormat.size(-5) == "unknown size")
        #expect(GalleryFormat.size(2_048) == "2 kB")
        #expect(GalleryFormat.size(512_000) == "500 kB")
        #expect(GalleryFormat.size(3_355_443) == "3.2 MB")
        #expect(GalleryFormat.size(5_242_880) == "5 MB")
        let date = Date(timeIntervalSince1970: 1_795_000_000)
        #expect(GalleryFormat.dateTime(date) == ActivityFormat.formatted(date, "d MMM yyyy, HH:mm"))
        #expect(ActivityFormat.formatted(date, "MMM d, HH:mm", in: .gmt) == "Nov 18, 11:06")
    }

    @Test func aPageLinkKeepsItsQueryAndItsPlace() throws {
        let defaults = try #require(UserDefaults(suiteName: "tests-\(UUID().uuidString)"))
        defaults.set("https://climb.example", forKey: "activeInstance")
        let store = InstanceStore(defaults: defaults)
        #expect(store.pageURL("/profile?tab=account")?.absoluteString == "https://climb.example/profile?tab=account")
        #expect(store.pageURL(ProfileAccountSection.signOutEverywhere)?.absoluteString
            == "https://climb.example/profile?tab=account#sign-out-everywhere")
        #expect(store.pageURL("/privacy")?.absoluteString == "https://climb.example/privacy")
    }

    @Test func theGradeScaleTheAccountPrefersIsRemembered() throws {
        let defaults = try #require(UserDefaults(suiteName: "tests-\(UUID().uuidString)"))
        #expect(GradeScalePreference.prefersFont(instance: "a", defaults: defaults))
        GradeScalePreference.remember("v", instance: "a", defaults: defaults)
        #expect(!GradeScalePreference.prefersFont(instance: "a", defaults: defaults))
        #expect(GradeScalePreference.prefersFont(instance: "b", defaults: defaults))
        GradeScalePreference.remember("font", instance: "a", defaults: defaults)
        #expect(GradeScalePreference.prefersFont(instance: "a", defaults: defaults))
    }

    @Test func loadingTheProfileRemembersTheScale() async throws {
        let model = ProfileViewModel(service: FixtureProfileService())
        await model.load()
        await model.setGradeScale(preferFont: false)
        #expect(GradeScalePreference.prefersFont(instance: "fixture") == false)
        await model.setGradeScale(preferFont: true)
        #expect(GradeScalePreference.prefersFont(instance: "fixture"))
    }
}
