#if DEBUG
import Foundation

/// UI tests: the visitor's gyms from `FixtureGymService`'s samples, with no network. Only the first gym has
/// sections and a map.
final class FixtureVisitorGymProtocol: URLProtocol {
    static func session() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [FixtureVisitorGymProtocol.self]
        return URLSession(configuration: configuration)
    }

    override class func canInit(with request: URLRequest) -> Bool {
        true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        let data = request.url.flatMap(Self.answer)
        let response = HTTPURLResponse(
            url: request.url!, statusCode: data == nil ? 404 : 200, httpVersion: nil, headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: data ?? Data())
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}

    private static let gyms = [
        VisitorGym(id: FixtureGymService.gymId, name: "Boulder Gym", address: "Hallenstraße 4, 80331 Munich"),
        VisitorGym(
            id: UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000a002")!, name: "Blockhaus",
            address: "Am Alten Güterbahnhof 12, 86150 Augsburg"),
        VisitorGym(
            id: UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000a003")!, name: "Kletterfabrik",
            address: "Werkstraße 9, 90402 Nuremberg"),
    ]

    private static func answer(_ url: URL) -> Data? {
        let parts = url.path().split(separator: "/").map(String.init)
        switch parts.count {
        case 3:
            let isFirst = url.query() != "page=1"
            return json(VisitorGymsPage(
                gyms: Array(isFirst ? gyms.prefix(2) : gyms.suffix(1)), nextPage: isFirst ? 1 : nil))
        case 4:
            return UUID(uuidString: parts[2]).flatMap(gym).flatMap(json)
        case 6:
            guard let id = UUID(uuidString: parts[4]) else {
                return nil
            }
            return parts[3] == "sections" ? section(id).flatMap(json) : boulder(id).flatMap(json)
        default:
            return nil
        }
    }

    private static func json<Answer: Encodable>(_ answer: Answer) -> Data? {
        try? JSONEncoder().encode(answer)
    }

    private static func gym(_ id: UUID) -> VisitorGym? {
        guard var found = gyms.first(where: { $0.id == id }) else {
            return nil
        }
        let isFirst = id == FixtureGymService.gymId
        found.sections = isFirst ? FixtureGymService.mapSections : []
        found.map = isFirst ? FixtureGymService.mapDocument : nil
        found.mapBoulders = isFirst ? FixtureGymService.visitorMapBoulders : []
        return found
    }

    private static func section(_ id: UUID) -> VisitorGymSection? {
        FixtureGymService.mapSection(id).map { section in
            VisitorGymSection(
                id: id, gymId: FixtureGymService.gymId, name: section.name,
                boulders: section.boulders.map(visitorBoulder), nextReset: nextReset(of: id))
        }
    }

    private static func boulder(_ id: UUID) -> VisitorGymBoulderAnswer? {
        guard let found = FixtureGymService.mapStanding.first(where: { $0.id == id }),
              let sectionId = FixtureGymService.mapBoulders.first(where: { $0.id == id })?.sectionId,
              let section = FixtureGymService.mapSection(sectionId)
        else {
            return nil
        }
        return VisitorGymBoulderAnswer(
            gymId: FixtureGymService.gymId, sectionId: sectionId, sectionName: section.name,
            boulder: visitorBoulder(found), nextReset: nextReset(of: sectionId))
    }

    private static func nextReset(of sectionId: UUID) -> CalendarDay? {
        FixtureGymService.mapSections.first { $0.id == sectionId }?.nextReset
    }

    private static func visitorBoulder(_ boulder: SectionBoulder) -> VisitorGymBoulder {
        VisitorGymBoulder(
            id: boulder.id, name: boulder.name, grade: boulder.grade, holdColor: boulder.holdColor,
            setOn: boulder.setOn, rule: boulder.rule,
            place: FixtureGymService.mapBoulders.first { $0.id == boulder.id }?.place,
            styles: FixtureGymService.sampleTags(boulder.id)?.styles,
            holdTypes: FixtureGymService.sampleTags(boulder.id)?.holdTypes)
    }
}
#endif
