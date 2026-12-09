import Foundation
import Testing
@testable import Blocwerk

/// Styles as the boulders document carries them: the built-in ones with Fingery, a wall's own (`wallStyles`), and names
/// the app cannot read, which are shown as they are and never dropped by a save.
@MainActor
struct WallStylesTests {
    private let slab = BouldersDocumentStyle(name: "Slab", flag: 65536, hidden: false)
    private let roof = BouldersDocumentStyle(name: "Roof", flag: 131072, hidden: true)

    private func document(styles: String, wallStyles: String?) throws -> BouldersDocument {
        let own = wallStyles.map { #","wallStyles":\#($0)"# } ?? ""
        let json = """
        {"v":1,"wallId":"6b1b0c2e-0000-4a6f-9c11-000000000000","boulders":[
        {"id":"6b1b0c2e-1111-4a6f-9c11-000000000001","name":"Pinky","grade":"6A","generation":1,"draft":null,
        "isHistoric":false,"isArchived":false,"createdAt":"2026-11-01T10:00:00+00:00","publishedAt":null,"setBy":"Alex",
        "noMatch":false,"kickboardFootholdsOn":false,"handsFollowFeet":false,"footColorOnly":null,
        "stats":{"ascents":0,"ratingCount":0,"ratingAverage":null},"holds":[],"customRule":null,"styles":\(styles),
        "parentBoulderId":null,"holdType":null,"holdTypes":null}]\(own)}
        """
        return try DocumentDecoder.decode(BouldersDocument.self, from: Data(json.utf8))
    }

    @Test func aWallsOwnStylesAreReadAndNamesTheAppDoesNotKnowAreKept() throws {
        let doc = try document(
            styles: #"["Fingery","slab","Roof","Overhang"]"#,
            wallStyles: #"[{"name":"Slab","flag":65536,"hidden":false},{"name":"Roof","flag":131072,"hidden":true}]"#)
        #expect(doc.wallStyles == [slab, roof])
        #expect(doc.boulders[0].styles == ["Fingery", "slab", "Roof", "Overhang"])
        let catalog = doc.styleCatalog
        #expect(catalog.value(of: doc.boulders[0].styles ?? []) == 512 | 65536 | 131072)
        #expect(catalog.unknownNames(in: doc.boulders[0].styles ?? []) == ["Overhang"])
        #expect(catalog.known == 1023 | 65536 | 131072)
    }

    @Test func aDocumentWithoutWallStylesHasTheBuiltInOnesWithFingery() throws {
        let doc = try document(styles: #"["Fingery","Slab"]"#, wallStyles: nil)
        #expect(doc.wallStyles == nil && doc.styleCatalog == .builtIn)
        #expect(BoulderStyleCatalog.builtIn.known == 1023)
        #expect(BoulderStyleFlags.all.last?.label == "Fingery")
        #expect(doc.styleCatalog.value(of: doc.boulders[0].styles ?? []) == 512)
        #expect(doc.styleCatalog.unknownNames(in: doc.boulders[0].styles ?? []) == ["Slab"])
    }

    @Test func theDocumentRoundTripsWithItsWallStyles() throws {
        let doc = try document(styles: #"["Slab"]"#, wallStyles: #"[{"name":"Slab","flag":65536,"hidden":false}]"#)
        let again = try JSONDecoder().decode(BouldersDocument.self, from: try JSONEncoder().encode(doc))
        #expect(again == doc)
    }

    @Test func aHiddenStyleIsOfferedOnlyWhileTheBoulderHasIt() {
        let catalog = BoulderStyleCatalog(own: [roof, slab, BouldersDocumentStyle(name: "Stray", flag: 3, hidden: false)])
        #expect(catalog.definitions.map(\.label).suffix(2) == ["Slab", "Roof"])
        #expect(!catalog.offered().contains { $0.label == "Roof" })
        #expect(catalog.offered(current: 131072).contains { $0.label == "Roof" })
        #expect(catalog.offered().last?.icon == BoulderStyleCatalog.customIcon)
    }

    @Test func aReviseSendsTheStylesItKnowsOnlyWithChangedStyles() {
        let loaded = BoulderDraft(id: UUID(), name: "Pinky", grade: "6A", isDraft: false, styles: 512, knownStyles: 66559, holds: [])
        let request = UUID()
        func body(_ draft: BoulderDraft) -> [String: JSONValue] {
            SetterRequest.revise(draft, original: loaded, wallId: UUID(), requestId: request).2
        }
        #expect(body(loaded)["knownStyles"] == nil)
        var changed = loaded
        changed.styles = 512 | 65536
        #expect(body(changed)["styles"] == .number(66048) && body(changed)["knownStyles"] == .number(66559))
        let historic = SetterRequest.revise(changed, original: nil, wallId: UUID(), requestId: request).2
        #expect(historic["knownStyles"] == .number(66559))
        #expect(SetterRequest.create(changed, wallId: UUID(), requestId: request).2["knownStyles"] == nil)
    }

    @Test func aQueuedReviseFromAnOlderAppStillDecodes() throws {
        let draft = BoulderDraft(id: UUID(), name: "Pinky", grade: nil, isDraft: false, styles: 3, knownStyles: 1023, holds: [])
        var fields = try #require(try JSONSerialization.jsonObject(with: JSONEncoder().encode(draft)) as? [String: Any])
        fields["knownStyles"] = nil
        let older = try JSONDecoder().decode(BoulderDraft.self, from: JSONSerialization.data(withJSONObject: fields))
        #expect(older.knownStyles == nil && older.styles == 3)
    }

    // MARK: The chips

    /// The fixture wall with Pinky tagged `names`, and the wall's own Slab and hidden Roof.
    private func wall(pinky names: [String]) async throws -> WallData {
        let wall = try await FixtureWallDataSource().wall(WallFixtureIDs.wide)
        let docs = try #require(wall.boulders)
        let boulders = try docs.boulders.map { boulder in
            guard boulder.id == WallFixtureIDs.pinky else {
                return boulder
            }
            var fields = try #require(try JSONSerialization.jsonObject(with: JSONEncoder().encode(boulder)) as? [String: Any])
            fields["styles"] = names
            return try JSONDecoder().decode(BouldersDocumentBoulder.self, from: JSONSerialization.data(withJSONObject: fields))
        }
        return WallData(
            wall: wall.wall, holds: wall.holds,
            boulders: BouldersDocument(v: docs.v, wallId: docs.wallId, boulders: boulders, wallStyles: [slab, roof]),
            comments: wall.comments, mine: wall.mine)
    }

    @Test func theReviseFormOffersTheWallsStylesAndKeepsTheOnesItCannotRead() async throws {
        let model = BoulderEditorModel(wallId: WallFixtureIDs.wide, mode: .revise(WallFixtureIDs.pinky))
        model.prepare(with: try await wall(pinky: ["Fingery", "Roof", "Overhang"]))
        #expect(model.styles == 512 | 131072)
        #expect(model.styleOptions.map(\.label).suffix(3) == ["Fingery", "Slab", "Roof"])
        #expect(model.keptStyleNames == ["Overhang"])
        model.styles &= ~131072
        // Switched off, the hidden style stays a chip until the form is left.
        #expect(model.styleOptions.contains { $0.label == "Roof" })
        let draft = model.draft(isDraft: false)
        #expect(draft.styles == 512 && draft.knownStyles == 1023 | 65536 | 131072)
    }

    @Test func aNewBoulderIsNotOfferedAHiddenStyleNorNamesKeptOnes() async throws {
        let model = BoulderEditorModel(wallId: WallFixtureIDs.wide, mode: .create(variantOf: nil))
        model.prepare(with: try await wall(pinky: ["Roof", "Overhang"]))
        #expect(model.styleOptions.map(\.label).suffix(2) == ["Fingery", "Slab"])
        #expect(model.keptStyleNames.isEmpty && model.draft(isDraft: false).knownStyles == nil)
    }

    @Test func theBrowserFilesBouldersUnderTheWallsStylesButHasNoCardForAHiddenOne() async throws {
        let data = try await wall(pinky: ["Slab", "Roof"])
        let families = BoulderFamilies.rows(data.visibleBoulders)
        let facets = BoulderFacetIndex.facets(data.visibleBoulders, families: families, holds: data.holds, styles: data.styleCatalog)
        let offered = data.styleCatalog.offered()
        let counts = BoulderBrowseCounts(
            families: families, facets: facets, mine: data.mine, hasMarks: false, styles: offered, holdTypes: data.holdTypeOptions)
        let slabCard = try #require(offered.first { $0.label == "Slab" })
        #expect(counts.count(of: .style(slabCard)) >= 1)
        #expect(!offered.contains { $0.label == "Roof" })
        #expect(data.holdTypeOptions == BoulderHoldTypeFlags.all)
    }
}
