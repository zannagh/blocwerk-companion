import Foundation
@testable import Blocwerk

/// What the tests of styles and hold types share.
enum SectionStyleSamples {
    static let gym = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000a001")!
    static let section = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000e001")!
    static let boulder = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000f001")!

    static let dynamic = SectionTag(isStyle: true, name: "Dynamic")
    static let power = SectionTag(isStyle: true, name: "Power")
    static let technical = SectionTag(isStyle: true, name: "Technical")
    static let crimp = SectionTag(isStyle: false, name: "Crimp")

    static let tags = #"{"styles":["Technical"],"holdTypes":[],"votedStyles":[{"name":"Power","count":1},{"name":"Dynamic","count":2}],"votedHoldTypes":[{"name":"Crimp","count":3}]}"#

    static func detailJSON(_ more: String = "") -> String {
        #"{"id":"6b1b0c2e-1111-4a6f-9c11-00000000f001","gymId":"6b1b0c2e-1111-4a6f-9c11-00000000a001","gymName":"Gym","sectionId":"6b1b0c2e-1111-4a6f-9c11-00000000e001","sectionName":"Slab","isSectionClosed":false,"name":"Yellow","grade":"5+","holdColor":"yellow","setOn":null,"rule":null,"isArchived":false,"isTakenDown":false,"addedBy":null,"addedByMe":false,"mayTakePart":true,"mayModerate":false,"shownAs":"Named","rating":{"average":null,"count":0,"mine":null},"logs":[]\#(more)}"#
    }

    static let voted = detailJSON(#","maySayStyles":true,"myStyles":null,"tags":\#(tags)"#)

    static func detail(_ json: String = voted) throws -> SectionBoulderDetail {
        try DocumentDecoder.decode(SectionBoulderDetail.self, from: Data(json.utf8))
    }

    static func listed(_ name: String, gym: [String] = [], dynamic count: Int = 0, color: String = "red") -> SectionBoulder {
        SectionBoulder(
            id: UUID(), name: name, grade: "6A", holdColor: color, setOn: nil, rule: nil, isTakenDown: false, myBest: nil,
            tags: SectionTags(styles: gym, votedStyles: count > 0 ? [SectionTagCount(name: "Dynamic", count: count)] : []))
    }

    static func service(_ answer: @escaping @Sendable (URLRequest) -> (Int, String)) -> (APIGymService, URL) {
        let (session, base) = StubURLProtocol.session { request in
            let (status, text) = answer(request)
            return (status, Data(text.utf8))
        }
        return (APIGymService(client: APIClient(baseURL: base, session: session)), base)
    }
}
