import Foundation
import Testing
@testable import Blocwerk

/// Hold types as the boulders document carries them: the built-in ones, a wall's own (`wallHoldTypes`), sent as
/// `custom-<bit>`, and names the app cannot read, which are shown as they are and never dropped by a save.
@MainActor
struct WallHoldTypesTests {
    private let volume = BouldersDocumentHoldType(name: "Volume", flag: 65536, hidden: false)
    private let tufa = BouldersDocumentHoldType(name: "Tufa", flag: 131072, hidden: true)

    private func document(holdTypes: String, wallHoldTypes: String?) throws -> BouldersDocument {
        let own = wallHoldTypes.map { #","wallHoldTypes":\#($0)"# } ?? ""
        let json = """
        {"v":1,"wallId":"6b1b0c2e-0000-4a6f-9c11-000000000000","boulders":[
        {"id":"6b1b0c2e-1111-4a6f-9c11-000000000001","name":"Pinky","grade":"6A","generation":1,"draft":null,
        "isHistoric":false,"isArchived":false,"createdAt":"2026-11-01T10:00:00+00:00","publishedAt":null,"setBy":"Alex",
        "noMatch":false,"kickboardFootholdsOn":false,"handsFollowFeet":false,"footColorOnly":null,
        "stats":{"ascents":0,"ratingCount":0,"ratingAverage":null},"holds":[],"customRule":null,"styles":null,
        "parentBoulderId":null,"holdType":null,"holdTypes":\(holdTypes)}]\(own)}
        """
        return try DocumentDecoder.decode(BouldersDocument.self, from: Data(json.utf8))
    }

    @Test func aWallsOwnHoldTypesAreReadAndNamesTheAppDoesNotKnowAreKept() throws {
        let doc = try document(
            holdTypes: #"["Crimp","heel-hook","volume","Tufa","Undercling"]"#,
            wallHoldTypes: #"[{"name":"Volume","flag":65536,"hidden":false},{"name":"Tufa","flag":131072,"hidden":true}]"#)
        #expect(doc.wallHoldTypes == [volume, tufa])
        let catalog = doc.holdTypeCatalog
        let names = doc.boulders[0].holdTypes ?? []
        #expect(catalog.value(of: names) == 2 | 32 | 65536 | 131072)
        #expect(catalog.unknownNames(in: names) == ["Undercling"])
        #expect(catalog.known == 127 | 65536 | 131072)
        #expect(catalog.value(of: ["custom-16", "custom-18"]) == 65536)
    }

    @Test func aDocumentWithoutWallHoldTypesHasTheBuiltInOnes() throws {
        let doc = try document(holdTypes: #"["Pinch","Volume"]"#, wallHoldTypes: nil)
        #expect(doc.wallHoldTypes == nil && doc.holdTypeCatalog == .builtIn)
        #expect(BoulderHoldTypeCatalog.builtIn.known == 127)
        #expect(BoulderHoldTypeCatalog.builtIn.offered() == BoulderHoldTypeFlags.all)
        #expect(doc.holdTypeCatalog.value(of: doc.boulders[0].holdTypes ?? []) == 4)
        #expect(doc.holdTypeCatalog.unknownNames(in: doc.boulders[0].holdTypes ?? []) == ["Volume"])
    }

    @Test func theDocumentRoundTripsWithItsWallHoldTypes() throws {
        let doc = try document(
            holdTypes: #"["Volume"]"#, wallHoldTypes: #"[{"name":"Volume","flag":65536,"hidden":false}]"#)
        let again = try JSONDecoder().decode(BouldersDocument.self, from: try JSONEncoder().encode(doc))
        #expect(again == doc && again.wallHoldTypes == [volume])
    }

    @Test func aHiddenHoldTypeIsOfferedOnlyWhileTheBoulderHasIt() {
        let catalog = BoulderHoldTypeCatalog(own: [tufa, volume, BouldersDocumentHoldType(name: "Stray", flag: 3, hidden: false)])
        #expect(catalog.definitions.map(\.label).suffix(3) == ["Toe hook", "Volume", "Tufa"])
        #expect(!catalog.offered().contains { $0.label == "Tufa" })
        #expect(catalog.offered(current: 131072).contains { $0.label == "Tufa" })
        #expect(catalog.offered().last?.icon == BoulderHoldTypeCatalog.customIcon)
    }

    @Test func aWallsOwnTypeIsSentAsItsBitAndBuiltInOnesByName() {
        let catalog = BoulderHoldTypeCatalog(own: [volume, tufa])
        #expect(catalog.keys(of: 2 | 32 | 131072 | 65536) == ["Crimp", "Heel hook", "custom-16", "custom-17"])
        // A bit the wall has no type for is never sent.
        #expect(catalog.keys(of: 1 | 262_144) == ["Jug"])
        #expect(BoulderHoldTypeCatalog.slug(of: 1 << 30) == "custom-30")
    }

    @Test func aReviseSendsTheHoldTypesItKnowsOnlyWithChangedHoldTypes() {
        let loaded = BoulderDraft(
            id: UUID(), name: "Pinky", grade: "6A", isDraft: false, holdTypes: ["Crimp"], knownHoldTypes: 65663, holds: [])
        let request = UUID()
        func body(_ draft: BoulderDraft) -> [String: JSONValue] {
            SetterRequest.revise(draft, original: loaded, wallId: UUID(), requestId: request).2
        }
        #expect(body(loaded)["knownHoldTypes"] == nil && body(loaded)["holdTypes"] == nil)
        var changed = loaded
        changed.holdTypes = ["Crimp", "custom-16"]
        #expect(body(changed)["holdTypes"] == .array([.string("Crimp"), .string("custom-16")]))
        #expect(body(changed)["knownHoldTypes"] == .number(65663))
        let historic = SetterRequest.revise(changed, original: nil, wallId: UUID(), requestId: request).2
        #expect(historic["knownHoldTypes"] == .number(65663))
        #expect(SetterRequest.create(changed, wallId: UUID(), requestId: request).2["knownHoldTypes"] == nil)
    }

    @Test func theBoulderPagesChipsSendKeysWithTheKnownHoldTypes() async throws {
        let (session, base) = StubURLProtocol.session { _ in (200, Data("{}".utf8)) }
        let actions = HTTPBoulderActionService(
            client: APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_test"), session: session))
        let catalog = BoulderHoldTypeCatalog(own: [volume, tufa])
        let change = BoulderHoldTypeChange(keys: catalog.keys(of: 1 | 65536), known: catalog.known)
        try await actions.setTags(WallFixtureIDs.wide, boulderId: WallFixtureIDs.pinky, styles: nil, holdTypes: change)
        try await actions.setTags(
            WallFixtureIDs.wide, boulderId: WallFixtureIDs.pinky, styles: BoulderStyleChange(value: 1, known: 1023), holdTypes: nil)
        let bodies = try StubURLProtocol.recorded(for: base).map { request in
            try #require(try JSONSerialization.jsonObject(with: request.httpBody ?? Data()) as? [String: Any])
        }
        #expect(bodies[0]["holdTypes"] as? [String] == ["Jug", "custom-16"])
        #expect(bodies[0]["knownHoldTypes"] as? Int == 127 | 65536 | 131072 && bodies[0]["styles"] == nil)
        #expect(bodies[1]["holdTypes"] == nil && bodies[1]["knownHoldTypes"] == nil)
    }

    @Test func aQueuedReviseFromAnOlderAppStillDecodes() throws {
        let draft = BoulderDraft(id: UUID(), name: "Pinky", grade: nil, isDraft: false, holdTypes: ["Jug"], knownHoldTypes: 127, holds: [])
        var fields = try #require(try JSONSerialization.jsonObject(with: JSONEncoder().encode(draft)) as? [String: Any])
        fields["knownHoldTypes"] = nil
        let older = try JSONDecoder().decode(BoulderDraft.self, from: JSONSerialization.data(withJSONObject: fields))
        #expect(older.knownHoldTypes == nil && older.holdTypes == ["Jug"])
    }

    // MARK: The chips and the browser

    /// The fixture wall with Pinky's hold types set to `names`, and (unless `own` is false) the wall's own Volume and
    /// hidden Tufa.
    private func wall(pinky names: [String], own: Bool = true) async throws -> WallData {
        let wall = try await FixtureWallDataSource().wall(WallFixtureIDs.wide)
        let docs = try #require(wall.boulders)
        let boulders = try docs.boulders.map { boulder in
            guard boulder.id == WallFixtureIDs.pinky else {
                return boulder
            }
            var fields = try #require(try JSONSerialization.jsonObject(with: JSONEncoder().encode(boulder)) as? [String: Any])
            fields["holdTypes"] = names
            return try JSONDecoder().decode(BouldersDocumentBoulder.self, from: JSONSerialization.data(withJSONObject: fields))
        }
        var document = BouldersDocument(v: docs.v, wallId: docs.wallId, boulders: boulders, wallStyles: docs.wallStyles)
        document.wallHoldTypes = own ? [volume, tufa] : nil
        return WallData(wall: wall.wall, holds: wall.holds, boulders: document, comments: wall.comments, mine: wall.mine)
    }

    @Test func theReviseFormOffersTheWallsHoldTypesAndKeepsTheOnesItCannotRead() async throws {
        let model = BoulderEditorModel(wallId: WallFixtureIDs.wide, mode: .revise(WallFixtureIDs.pinky))
        model.prepare(with: try await wall(pinky: ["Crimp", "Tufa", "Undercling"]))
        #expect(model.holdTypes == 2 | 131072)
        #expect(model.holdTypeOptions.map(\.label).suffix(3) == ["Toe hook", "Volume", "Tufa"])
        #expect(model.keptHoldTypeNames == ["Undercling"])
        model.holdTypes = 2 | 65536
        // Switched off, the hidden type stays a chip until the form is left.
        #expect(model.holdTypeOptions.contains { $0.label == "Tufa" })
        let draft = model.draft(isDraft: false)
        #expect(draft.holdTypes == ["Crimp", "custom-16"] && draft.knownHoldTypes == 127 | 65536 | 131072)
    }

    @Test func anOlderInstanceStillSendsTheBuiltInNamesAndKnows127() async throws {
        let model = BoulderEditorModel(wallId: WallFixtureIDs.wide, mode: .revise(WallFixtureIDs.pinky))
        model.prepare(with: try await wall(pinky: ["Pinch", "Volume"], own: false))
        #expect(model.holdTypes == 4 && model.holdTypeOptions == BoulderHoldTypeFlags.all)
        #expect(model.keptHoldTypeNames == ["Volume"])
        let draft = model.draft(isDraft: false)
        #expect(draft.holdTypes == ["Pinch"] && draft.knownHoldTypes == 127)
    }

    @Test func aNewBoulderSendsNoHoldTypes() async throws {
        let model = BoulderEditorModel(wallId: WallFixtureIDs.wide, mode: .create(variantOf: nil))
        model.prepare(with: try await wall(pinky: ["Tufa", "Undercling"]))
        #expect(!model.holdTypeOptions.contains { $0.label == "Tufa" })
        #expect(model.keptHoldTypeNames.isEmpty)
        let draft = model.draft(isDraft: false)
        #expect(draft.holdTypes == nil && draft.knownHoldTypes == nil)
    }

    @Test func theBrowserFilesBouldersUnderTheWallsHoldTypesButHasNoCardForAHiddenOne() async throws {
        let data = try await wall(pinky: ["Volume", "Tufa"])
        let families = BoulderFamilies.rows(data.visibleBoulders)
        let facets = BoulderFacetIndex.facets(
            data.visibleBoulders, families: families, holds: data.holds, holdTypes: data.holdTypeCatalog)
        let counts = BoulderBrowseCounts(
            families: families, facets: facets, mine: data.mine, hasMarks: false, holdTypes: data.holdTypeOptions)
        let volumeCard = try #require(data.holdTypeOptions.first { $0.label == "Volume" })
        #expect(counts.count(of: .holdType(volumeCard)) == 1)
        #expect(!data.holdTypeOptions.contains { $0.label == "Tufa" })
        let family = try #require(families.first { $0.key == WallFixtureIDs.pinky || $0.value.variantIds.contains(WallFixtureIDs.pinky) })
        #expect(BoulderScope.holdType(volumeCard).matches([], facets: facets[family.key], mine: data.mine))
        // The hidden type still files the boulder, so a filter kept from before it was hidden finds it.
        #expect((facets[family.key]?.holdTypes ?? 0) & 131072 != 0)
        // Only types the app cannot read: the server files the boulder under those, so no grip is inferred.
        let pinky = try #require(data.visibleBoulders.first { $0.id == WallFixtureIDs.pinky })
        // Every hold of Pinky made a crimp, so the holds suggest one.
        let crimps = Dictionary(pinky.holds.map { mark in
            (mark.holdId, HoldsDocumentHold(
                id: mark.holdId, panelId: nil, generation: 1, x: 0, y: 0, radius: 0, color: nil, category: "Hand",
                handType: "Crimp", onKickboard: false, isVirtual: false, kept: false, stackedOn: nil, shape: nil,
                control: nil, holes: nil))
        }, uniquingKeysWith: { first, _ in first })
        #expect(BoulderFacetIndex.inferredHoldType(of: pinky, holds: crimps) == 2)
        var fields = try #require(try JSONSerialization.jsonObject(with: JSONEncoder().encode(pinky)) as? [String: Any])
        fields["holdTypes"] = ["Undercling"]
        let unread = try JSONDecoder().decode(BouldersDocumentBoulder.self, from: JSONSerialization.data(withJSONObject: fields))
        #expect(BoulderFacetIndex.holdTypes(of: unread, holds: crimps, catalog: data.holdTypeCatalog) == 0)
    }
}
