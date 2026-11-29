import Foundation
import Testing
@testable import Blocwerk

private struct DifferentVariants: VariantService {
    let kept: [UUID]

    func setParent(_ wallId: UUID, boulderId: UUID, parentId: UUID?) async throws -> VariantLinks {
        VariantLinks(boulderId: boulderId, parentId: parentId, variantIds: [])
    }

    func setVariants(_ wallId: UUID, boulderId: UUID, variantIds: [UUID]) async throws -> VariantLinks {
        VariantLinks(boulderId: boulderId, parentId: nil, variantIds: kept)
    }
}

@MainActor
struct MarkVariantTests {
    private let wallId = WallFixtureIDs.variants
    private let parent = UUID(uuidString: "8e8bd3a3-9bc6-4180-9876-9b98cd2d300d")!
    private let easy = UUID(uuidString: "3603af70-e71a-487e-9789-b9c7f071d0b7")!

    private func choices(for boulder: UUID) async throws -> VariantChoices {
        let wall = try await FixtureWallDataSource().wall(wallId)
        return VariantChoices(boulderId: boulder, boulders: wall.visibleBoulders, meta: nil)
    }

    @Test func aParentOffersTheWallAndKeepsItsDraftVariantLinked() async throws {
        let choices = try await choices(for: parent)
        #expect(choices.parentId == nil && choices.choices.count == 5 && choices.unlistedVariants == 1)
        #expect(choices.choices.count { $0.isVariant } == 2)
        let model = MarkVariantModel(wallId: wallId, boulderId: parent)
        model.show(choices)
        #expect(model.asParent && model.checked.count == 2 && model.confirmTitle == "Confirm 2 variants")
    }

    @Test func aVariantSeesItsParentAndSiblingsAsTheWebSaysThem() async throws {
        let choices = try await choices(for: easy)
        let model = MarkVariantModel(wallId: wallId, boulderId: easy)
        model.show(choices)
        #expect(!model.asParent && model.parentChoice == parent)
        let parentChoice = try #require(choices.choices.first { $0.isParent })
        #expect(parentChoice.id == parent && parentChoice.variantCount == 2)
        let sibling = try #require(choices.choices.first { $0.isSibling })
        #expect(sibling.parentName == "Family parent")
        // The variants mode leaves siblings out; the parent mode lists them (picking one makes its parent the parent).
        #expect(model.visible.contains { $0.id == sibling.id })
        model.asParent = true
        #expect(!model.visible.contains { $0.id == sibling.id })
        model.search = "mark"
        #expect(model.visible.allSatisfy { $0.name.lowercased().contains("mark") })
    }

    @Test func whatTheInstanceStoredWinsWhenItDiffers() async throws {
        let model = MarkVariantModel(wallId: wallId, boulderId: parent)
        model.show(try await choices(for: parent))
        let kept = try #require(model.checked.first)
        #expect(!(await model.confirm(DifferentVariants(kept: [kept]))))
        #expect(model.checked == [kept] && model.storedNote != nil)
        #expect(await model.confirm(DifferentVariants(kept: [kept])))
    }

    @Test func theLinksUseTheDeviceRoutesAndBodies() async throws {
        let boulder = parent
        let (session, base) = StubURLProtocol.session { request in
            (200, Data(#"{"boulderId":"\#(WallPaths.id(boulder))","parentId":null,"variantIds":[]}"#.utf8))
        }
        let links = HTTPVariantService(client: APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_test"), session: session))
        _ = try await links.setParent(wallId, boulderId: boulder, parentId: nil)
        _ = try await links.setVariants(wallId, boulderId: boulder, variantIds: [easy])
        let recorded = StubURLProtocol.recorded(for: base)
        let prefix = "/api/v1/walls/\(WallPaths.id(wallId))/boulders/\(WallPaths.id(boulder))/"
        #expect(recorded.map { "\($0.httpMethod ?? "") \($0.url?.path() ?? "")" } == ["PUT \(prefix)parent", "PUT \(prefix)variants"])
        #expect(String(decoding: recorded[0].httpBody ?? Data(), as: UTF8.self) == #"{"parentId":null}"#)
        #expect(String(decoding: recorded[1].httpBody ?? Data(), as: UTF8.self) == #"{"variantIds":["\#(WallPaths.id(easy))"]}"#)
    }
}
